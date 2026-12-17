-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 152, read off the player's ROM (field.gen2RomTables).
--
-- packScreen152 (all five): the PACK screen as the cartridge builds it.
-- Rather than re-describe Pack_InitGFX per cartridge (Gold / Silver /
-- Crystal / Prism fill rows 1-11 with one tile, blit the header row and the
-- DrawPocketName block; Polished draws a pocket bar, a left column string and
-- an LZ pack picture), the import RUNS the cartridge's own routines in the
-- SM83 interpreter (src/core/Sm83Lite133.lua) once per pocket and player
-- gender, then keeps what they left behind:
--   tm      rows 0-11 of wTilemap (20 x 12 tile ids)
--   at      the same cells of wAttrmap after _CGB_PackPals (palette, VRAM
--           bank, flips)
--   tiles   the VRAM tiles those cells name (2bpp, hex), pooled
--   pals    the BG palettes _CGB_PackPals copied (first `ld de` / length)
-- The home routines that wait on the LCD or VBlank (DelayFrame, WaitBGMap,
-- DisableLCD, the tile requests, ApplyAttrmap / ApplyPals) are given natively
-- by name; everything else is the cartridge's code.
--
-- packList152 (Gold / Silver / Crystal / Prism): the pocket list's geometry
--   ItemsPocketMenuHeader's menu_coords and MenuData rows / spacing, and
--   PlaceMenuItemQuantity's `ld de, n` (the count's cell from the name's) and
--   its glyph (`ld [hl], c`).
--
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set, the labels pret's.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function hex(bytes)
  local out = {}
  for i = 1, #bytes do out[i] = string.format("%02x", bytes[i]) end
  return table.concat(out)
end

-- the address an `ld a, [nn]` reads, and what follows it (cp / bit / and a / rra)
local function loadsIn(x, bank, a, cap)
  local list = {}
  local ops = H.decode(x, bank, a, cap or 40, true)
  for i, o in ipairs(ops) do
    if o.op == 0xFA then
      -- skip the `ld hl` / `ld bc` a test is interleaved with
      local j = i + 1
      while ops[j] and (ops[j].op == 0x21 or ops[j].op == 0x01) do j = j + 1 end
      local nx = ops[j]
      local kind = "other"
      if nx then
        if nx.op == 0xFE then kind = "cp"
        elseif nx.op == 0xCB or nx.op == 0xA7 or nx.op == 0x1F then kind = "gender"
        elseif nx.op == 0xE6 then kind = "and" end
      end
      list[#list + 1] = { addr = o.w, kind = kind }
    end
  end
  return list
end

-- the routines given natively: name -> how
local WAITS = { "DelayFrame", "DelayFrames", "WaitBGMap", "WaitBGMap2", "ApplyTilemap", "ApplyTilemapInVBlank",
  "DisableLCD", "EnableLCD", "ClearBGPalettes", "ClearPalettes", "SetPalettes", "ClearSprites", "HideSprites",
  "UpdateSprites", "SafeUpdateSprites", "PlayClickSFX", "PlaySFX", "WaitSFX", "Textbox", "TextBox",
  "LoadStandardMenuHeader", "WaitBGMap_DrawPackGFX" }
local BANKED_WAITS = { "ApplyAttrmap", "ApplyAttrMap", "ApplyPals", "ApplyAttrMapAndPals", "_CGB_FinishLayout" }
local COPIES = { "Request2bpp", "Get2bpp", "Copy2bpp" }

local function machine(x, ram)
  local Sm83 = require("src.core.Sm83Lite133")
  local cpu = Sm83.new({ rom = function(b, a) return byte(x, b, a) end, ram = ram })
  local vram1 = {}
  cpu.vram1 = vram1
  -- VRAM bank 1 (rVBK bit 0) kept apart from bank 0
  local plainWrite = cpu.write
  cpu.write = function(self, addr, v)
    if addr >= 0x8000 and addr < 0xA000 and (self.ram[0xFF4F] or 0) % 2 == 1 then
      vram1[addr] = v % 256
      return
    end
    return plainWrite(self, addr, v)
  end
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
  -- b:de -> hl, c tiles (Request2bpp's arguments on every cartridge); a source
  -- in WRAM is RAM (Polished's Request2bppInWRA6 hands D000 over)
  local function copy2bpp(c)
    local src, dst, n, bank = c.d * 256 + c.e, c.h * 256 + c.l, c.c, c.b
    if n == 0 then n = 256 end
    for i = 0, n * 16 - 1 do
      local s = src + i
      local v
      if s < 0x8000 then v = byte(x, s < 0x4000 and 0 or bank, s) else v = c.ram[s] end
      c:write(dst + i, v or 0)
    end
    ret(c)
  end
  for _, n in ipairs(COPIES) do
    local s = sym(x, n)
    if s and s.address < 0x4000 then hooks[s.address] = copy2bpp end
  end
  if x.version == "prism" then hooks[0x0008] = Sm83.prismFarcallHook end
  cpu.hooks, cpu.bankHooks = hooks, bankHooks
  -- hROMBank: the home code restores the bank from it, so it must hold the
  -- bank a run starts in (the label, else Bankswitch's own `ldh [n], a`)
  local hb = sym(x, "hROMBank")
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

local function tileBytes(cpu, id, bank1)
  -- BG tiles: $00-$7F at $9000 (vTiles2), $80-$FF at $8800 (vTiles1)
  local base = id < 0x80 and (0x9000 + id * 16) or (0x8800 + (id - 0x80) * 16)
  local out, any = {}, false
  for i = 0, 15 do
    local v = bank1 and cpu.vram1[base + i] or cpu.ram[base + i]
    out[i + 1] = v or 0
    if v and v ~= 0 then any = true end
  end
  return out, any
end

local function packScreen152(x)
  local init = sym(x, "Pack_InitGFX")
  local cgb = sym(x, "_CGB_PackPals")
  local draw = sym(x, "DrawPackGFX")
  if not (init and cgb and draw) then return nil end
  -- the tile and attribute maps (Prism's build carries no WRAM labels: its
  -- Pack_InitGFX's header loop starts at wTilemap, and Crystal's layout puts
  -- wAttrmap $939 after it)
  local tmBase, atBase
  do local s = sym(x, "wTilemap", "wTileMap") tmBase = s and s.address end
  if not tmBase then
    for _, o in ipairs(H.decode(x, init.bank, init.address, 40, true)) do
      if o.op == 0x21 and o.w >= 0xC000 and o.w < 0xE000 then
        local nx = H.decode(x, init.bank, o.pc + 3, 2, true)
        if nx[1] and nx[1].op == 0x3E and nx[2] and nx[2].op == 0x0E and nx[2].b1 == 20 then tmBase = o.w break end
      end
    end
  end
  do local s = sym(x, "wAttrmap", "wAttrMap") atBase = s and s.address end
  if tmBase and not atBase and x.version == "prism" then atBase = tmBase + 0x939 end
  if not (tmBase and atBase) then return nil end
  -- the pocket byte (the `and` that follows it in DrawPackGFX) and the gender
  -- / battle-type reads in DrawPackGFX and _CGB_PackPals
  local pocketAt, genderAt, zeroAt = nil, {}, {}
  for _, r in ipairs(loadsIn(x, draw.bank, draw.address, 40)) do
    if r.kind == "and" and not pocketAt then pocketAt = r.addr
    elseif r.kind == "cp" then zeroAt[r.addr] = true
    elseif r.kind == "gender" then genderAt[r.addr] = true end
  end
  for _, r in ipairs(loadsIn(x, cgb.bank, cgb.address, 20)) do
    if r.kind == "cp" then zeroAt[r.addr] = true
    elseif r.kind == "gender" then genderAt[r.addr] = true
    elseif r.addr ~= pocketAt then zeroAt[r.addr] = true end
  end
  do local s = sym(x, "wCurPocket") if s then pocketAt = s.address end end
  if not pocketAt then return nil end
  for a in pairs(genderAt) do zeroAt[a] = nil end
  -- how many pockets: Polished's per-gender pointer tables, else four
  local pockets = 4
  local mp, fp = sym(x, "MalePackGFX"), sym(x, "FemalePackGFX")
  if mp and fp and fp.address > mp.address then pockets = (fp.address - mp.address) / 2 end
  local genders = { "boy", "girl" }
  if sym(x, "EnbyPackGFX") then genders[3] = "enby" end
  if not next(genderAt) then genders = { "boy" } end -- Gold / Silver: one pack
  -- where the palettes land: _CGB_PackPals' first `ld de`, length from the
  -- `ld bc` / `ld c` after it
  local palDe, palLen
  for _, o in ipairs(H.decode(x, cgb.bank, cgb.address, 30, true)) do
    if o.op == 0x11 and not palDe then palDe = o.w
    elseif palDe and not palLen and o.op == 0x01 then palLen = o.w
    elseif palDe and not palLen and o.op == 0x0E then palLen = o.b1 end
    if palLen then break end
  end
  if not (palDe and palLen and palLen > 0 and palLen <= 64) then return nil end

  local pool, poolIdx = {}, {}
  local out = { pockets = pockets, genders = genders, screens = {}, pals = {}, pool = pool }
  for gi, g in ipairs(genders) do
    out.screens[g] = {}
    for p = 0, pockets - 1 do
      local ram = {}
      ram[pocketAt] = p
      for a in pairs(zeroAt) do ram[a] = 0 end
      for a in pairs(genderAt) do ram[a] = gi - 1 end
      local cpu = machine(x, ram)
      local ok1, why1 = cpu:call(init.bank, init.address, 400000)
      if not ok1 then return { error = "Pack_InitGFX " .. tostring(why1) } end
      -- the layout reads the same RAM (gender) and writes wAttrmap
      for a = atBase, atBase + 20 * 18 - 1 do ram[a] = 0 end
      cpu.sp = 0xDFF0
      local ok2, why2 = cpu:call(cgb.bank, cgb.address, 200000)
      if not ok2 then return { error = "_CGB_PackPals " .. tostring(why2) } end
      local tm, at, tiles = {}, {}, {}
      for i = 0, 20 * 12 - 1 do
        local t, a = ram[tmBase + i] or 0, ram[atBase + i] or 0
        tm[i + 1], at[i + 1] = t, a
        local key = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
        if tiles[key] == nil then
          local b, any = tileBytes(cpu, t, key >= 256)
          if any then
            local h = hex(b)
            if not poolIdx[h] then pool[#pool + 1] = h poolIdx[h] = #pool end
            tiles[key] = poolIdx[h]
          else
            tiles[key] = false
          end
        end
      end
      for k, v in pairs(tiles) do if v == false then tiles[k] = nil end end
      out.screens[g][p] = { tm = hex(tm), at = hex(at), tiles = tiles }
      if p == 0 then
        local pals = {}
        for i = 0, palLen / 2 - 1 do
          local lo, hi = ram[palDe + i * 2] or 0, ram[palDe + i * 2 + 1] or 0
          local v = lo + hi * 256
          pals[#pals + 1] = { math.floor((v % 32) * 255 / 31), math.floor((math.floor(v / 32) % 32) * 255 / 31),
            math.floor((math.floor(v / 1024) % 32) * 255 / 31) }
        end
        out.pals[g] = pals
      end
    end
  end
  return out
end
M._packScreen152 = packScreen152

-- the pocket list (Gold / Silver / Crystal / Prism): ItemsPocketMenuHeader
--   db flags / menu_coords left, top, right, bottom / dw .MenuData / db 1
--   .MenuData: db flags / db rows, spacing
-- and PlaceMenuItemQuantity's `ld de, n` + `ld [hl], glyph`
local function packList152(x)
  local hdr = sym(x, "ItemsPocketMenuHeader", "ItemsPocketMenuDataHeader")
  if not hdr then return nil end
  local left, top = byte(x, hdr.bank, hdr.address + 2), byte(x, hdr.bank, hdr.address + 1)
  local md = word(x, hdr.bank, hdr.address + 5)
  if not (left and top and md and md >= 0x4000 and md < 0x8000) then return nil end
  local rows, spacing = byte(x, hdr.bank, md + 1), byte(x, hdr.bank, md + 2)
  -- flags: bit 0 = no CANCEL row, bit 4 = the scroll arrows
  local out = { left = left, top = top, rows = rows, spacing = spacing, flags = byte(x, hdr.bank, md) }
  local q = sym(x, "PlaceMenuItemQuantity")
  if q then
    for _, o in ipairs(H.decode(x, q.bank, q.address, 24, true)) do
      if (o.op == 0x11 or o.op == 0x21) and not out.qtyStep and o.w < 0x100 then out.qtyStep = o.w
      elseif out.qtyStep and not out.qtyCode and (o.op == 0x36 or o.op == 0x3E) then
        -- `ld [hl], c` (Gold / Silver / Crystal / Prism) or `ld a, c / ld [hl+], a` (Polished)
        local okM, cm = pcall(x.readSourceTable, x, "charmap")
        local okC, g = pcall(x.textGlyph, x, okM and cm or nil, o.b1)
        out.qtyGlyph = okC and g or nil
        out.qtyCode = o.b1
      elseif o.op == 0x01 and out.qtyCode and not out.qtyDigits then out.qtyDigits = o.b1 % 16
      elseif o.op == 0xC9 then break end
    end
  end
  -- TMHM_DisplayPocketItems: the machine count's step from the move name
  -- (`ld bc, n / add hl, bc / ld [hl], glyph`)
  local tmd = sym(x, "TMHM_DisplayPocketItems")
  if tmd then
    local ops = H.decode(x, tmd.bank, tmd.address, 120, true)
    for i, o in ipairs(ops) do
      if o.op == 0x01 and o.w < 0x100 and ops[i + 1] and ops[i + 1].op == 0x09 and ops[i + 2] and ops[i + 2].op == 0x36 then
        out.tmQtyStep, out.tmQtyCode = o.w, ops[i + 2].b1
        break
      end
    end
  end
  -- ScrollingMenu_UpdateDisplay: the CANCEL row's string (a `ld de, s` handed
  -- to PlaceString; Crystal's .CancelString, Polished's
  -- ScrollingMenu_CancelString) and the "more below" glyph (`ld [hl], c`
  -- at the box's bottom-right corner)
  local upd = sym(x, "ScrollingMenu_UpdateDisplay")
  local place = sym(x, "PlaceString")
  local cs = sym(x, "ScrollingMenu_UpdateDisplay.CancelString", "ScrollingMenu_CancelString")
  local c2t = sym(x, "Coord2Tile")
  if upd then
    local ops = H.decode(x, upd.bank, upd.address, 140, true)
    for i, o in ipairs(ops) do
      if not cs and o.op == 0x11 and o.w >= 0x4000 and o.w < 0x8000 and ops[i + 1]
         and (ops[i + 1].op == 0xC3 or ops[i + 1].op == 0xCD) and place and ops[i + 1].w == place.address then
        cs = { bank = upd.bank, address = o.w }
      end
      -- the first is the "more above" mark at the top-right corner, the
      -- second the "more below" one at the bottom-right
      if o.op == 0x36 and i > 1 and ops[i - 1].op == 0xCD and c2t and ops[i - 1].w == c2t.address then
        if not out.upCode then out.upCode = o.b1 elseif not out.moreCode then out.moreCode = o.b1 end
      end
    end
  end
  if cs and x.version == "polishedcrystal" and x.gen2PolishedText then
    local okM, cm = pcall(x.readSourceTable, x, "charmap")
    local okT, chars = pcall(x.gen2PolishedText, x, cs.bank, cs.address, 0)
    if okT and type(chars) == "table" then
      local okG, str = pcall(x.gen2GlyphBytes, x, chars, okM and cm or nil)
      if okG and type(str) == "string" and str ~= "" then out.cancel = str end
    end
  elseif cs then
    local okM, cm = pcall(x.readSourceTable, x, "charmap")
    local chars = {}
    for i = 0, 12 do
      local c = byte(x, cs.bank, cs.address + i)
      if not c or c == 0x50 then break end
      local okC, g = pcall(x.textGlyph, x, okM and cm or nil, c)
      chars[#chars + 1] = okC and g or "?"
    end
    if #chars > 0 then out.cancel = table.concat(chars) end
  end
  return out
end
M._packList152 = packList152

-- packPockets152 (Polished): ItemAttributes' pocket byte per item index --
-- the cartridge's six pockets (ITEM, MEDICINE, BALL, TM_HM, BERRIES, KEY_ITEM
-- in its constants' order, wCurPocket = byte - 1); the item records keep the
-- port's four.  Key items are in their own table and are not listed.
local function packPockets152(x)
  if x.version ~= "polishedcrystal" then return nil end
  local attrs = sym(x, "ItemAttributes")
  if not (attrs and x.layout) then return nil end
  local okB, rowBytes = pcall(x.layout, x, "itemAttrBytes", 7)
  local okP, at = pcall(x.layout, x, "itemAttrPocketAt", 5)
  if not (okB and okP and rowBytes and at) then return nil end
  local out, n = {}, 0
  for i = 1, 255 do
    local v = byte(x, attrs.bank, attrs.address + (i - 1) * rowBytes + at)
    if not v then break end
    out[i] = v n = n + 1
  end
  return n > 0 and out or nil
end
M._packPockets152 = packPockets152

-- startMenuPrism152 (Prism): Prism's START menu is its own builder (no
-- StartMenu.Items label; Map and TreasureBag rows) --
--   columns  the menu header LoadMenuHeader takes (menu_coords left / right)
--   labels   .Items' `dw function, string` rows (the stride from the first
--            string), the strings decoded
--   vars     every `ld a, [nn]` the builder tests, with the `bit n` (or `and a`)
--            after it; an engine-flag bit names its EngineFlags row
--   lists    the builder RUN (SM83 interpreter) for every combination of
--            those bits: mask -> the slot ids it writes to wMenuItemsList
local function startMenuPrism152(x)
  if x.version ~= "prism" then return nil end
  local sm = sym(x, "StartMenu")
  local lmh = sym(x, "LoadMenuHeader")
  if not (sm and lmh) then return nil end
  local ops = H.decode(x, sm.bank, sm.address, 16, true)
  local hdr, builder
  for i, o in ipairs(ops) do
    if o.op == 0x21 and ops[i + 1] and ops[i + 1].op == 0xCD and ops[i + 1].w == lmh.address then
      hdr = o.w
      local nx = ops[i + 2]
      if nx and nx.op == 0xCD then builder = nx.w end
      break
    end
  end
  if not (hdr and builder) then return nil end
  local b = sm.bank
  local left, right = byte(x, b, hdr + 2), byte(x, b, hdr + 4)
  local md = word(x, b, hdr + 5)
  if not (left and right and md) then return nil end
  local listAt, itemsAt = word(x, b, md + 2), word(x, b, md + 6)
  if not (listAt and itemsAt and itemsAt >= 0x4000) then return nil end
  -- labels: `dw function, string`; the first string ends the table
  local first = word(x, b, itemsAt + 2)
  if not (first and first > itemsAt) then return nil end
  local count = (first - itemsAt) / 4
  if count ~= math.floor(count) or count < 5 or count > 16 then return nil end
  local okM, cm = pcall(x.readSourceTable, x, "charmap")
  local labels = {}
  for i = 0, count - 1 do
    local a = word(x, b, itemsAt + i * 4 + 2)
    local chars = {}
    for k = 0, 16 do
      local c = a and byte(x, b, a + k)
      if not c or c == 0x50 then break end
      local okC, g = pcall(x.textGlyph, x, okM and cm or nil, c)
      chars[#chars + 1] = okC and g or "?"
    end
    labels[i] = table.concat(chars)
  end
  -- the tests
  local vars, seen = {}, {}
  local bops = H.decode(x, b, builder, 90, true)
  -- `a` still holds the byte at a branch target (`bit 1, a / jr nz, L` ...
  -- L: `bit 4, a`): carry the last read across the jumps
  local lastAt, last = {}, nil
  local function add(addr, bitn)
    local key = addr .. ":" .. tostring(bitn)
    if bitn ~= nil and not seen[key] then seen[key] = true vars[#vars + 1] = { addr = addr, bit = bitn } end
  end
  for i, o in ipairs(bops) do
    if lastAt[o.pc] then last = lastAt[o.pc] end
    if o.op == 0xFA then
      last = o.w
      local nx = bops[i + 1]
      if nx and nx.op == 0xA7 then add(o.w, "nz") end
    elseif o.op == 0xCB and last and o.b1 >= 0x40 and o.b1 < 0x80 and o.b1 % 8 == 7 then
      add(last, math.floor((o.b1 - 0x40) / 8))
    elseif (o.op == 0x20 or o.op == 0x28) and last then
      lastAt[o.pc + 2 + (o.b1 >= 0x80 and o.b1 - 256 or o.b1)] = last
    elseif o.op == 0x3E or o.op == 0xAF then
      last = nil
    end
    if o.op == 0xC9 then break end
  end
  if #vars == 0 or #vars > 10 then return nil end
  -- name each: an EngineFlags row, or the RAM label
  local ef = sym(x, "EngineFlags")
  local ram = x.manifest and x.manifest.ramSymbols or {}
  local byAddr = {}
  for n, a in pairs(ram) do if type(a) == "number" then byAddr[a] = byAddr[a] or n end end
  for _, v in ipairs(vars) do
    if type(v.bit) == "number" and ef then
      for i = 0, 255 do
        local a, m = word(x, ef.bank, ef.address + i * 3), byte(x, ef.bank, ef.address + i * 3 + 2)
        if not (a and m) then break end
        if a == v.addr and m == 2 ^ v.bit then v.engineRow = i break end
      end
    end
    v.ram = byAddr[v.addr]
  end
  -- run the builder for every combination
  local lists = {}
  for mask = 0, 2 ^ #vars - 1 do
    local mem = {}
    for k, v in ipairs(vars) do
      if math.floor(mask / 2 ^ (k - 1)) % 2 == 1 then
        mem[v.addr] = (mem[v.addr] or 0) + (v.bit == "nz" and 1 or 2 ^ v.bit)
      end
    end
    local cpu = machine(x, mem)
    local ok = cpu:call(b, builder, 20000)
    if not ok then return { error = "builder" } end
    local n = mem[listAt] or 0
    local ids = {}
    for k = 1, math.min(n, 16) do ids[#ids + 1] = mem[listAt + k] or 0 end
    lists[mask] = table.concat(ids, ",")
  end
  return { columns = { left, right }, labels = labels, vars = vars, lists = lists }
end
M._startMenuPrism152 = startMenuPrism152

-- hpBar152 (Gold / Silver / Crystal): how the battle HP bar animates
-- (engine/battle/anim_hp_bar.asm), read off the code --
--   units     ComputeHPBarPixels' multiplier (`ld a, n / ldh [hMultiplier]`):
--             the bar's pixel count
--   short     .IsMaximumMoreThan48Pixels' `cp n`: below it the short loop
--             runs one more (finished) iteration
--   perStep   the DelayFrame calls on HPBarAnim_BGMapUpdate's battle path
--             (.finish), paid once per pixel the bar moves -- the HP number
--             jumps with the bar, there is no per-HP cost (that is Gen 1's
--             UpdateHPBar)
--   wait      AnimateHPBar's WaitBGMap calls x WaitBGMap's DelayFrames
local function hpBar152(x)
  local isMax = sym(x, "_AnimateHPBar.IsMaximumMoreThan48Pixels")
  local chp = sym(x, "ComputeHPBarPixels")
  local fin = sym(x, "HPBarAnim_BGMapUpdate.finish")
  local anim = sym(x, "AnimateHPBar")
  local delay, wbm = sym(x, "DelayFrame"), sym(x, "WaitBGMap")
  if not (isMax and chp and fin and anim and delay and wbm) then return nil end
  local out = {}
  for _, o in ipairs(H.decode(x, chp.bank, chp.address, 16, true)) do
    if o.op == 0x3E and o.b1 >= 16 and o.b1 <= 128 then out.units = o.b1 break end
  end
  for _, o in ipairs(H.decode(x, isMax.bank, isMax.address, 8, true)) do
    if o.op == 0xFE then out.short = o.b1 break end
  end
  local n = 0
  for _, o in ipairs(H.decode(x, fin.bank, fin.address, 10, true)) do
    if (o.op == 0xCD or o.op == 0xC3) and o.w == delay.address then n = n + 1 end
    if o.op == 0xC9 or o.op == 0xC3 then break end
  end
  out.perStep = n
  local per
  for _, o in ipairs(H.decode(x, 0, wbm.address, 6, true)) do
    if o.op == 0x0E then per = o.b1 break end
  end
  local calls = 0
  for _, o in ipairs(H.decode(x, anim.bank, anim.address, 6, true)) do
    if (o.op == 0xCD or o.op == 0xC3) and o.w == wbm.address then calls = calls + 1 end
    if o.op == 0xC9 then break end
  end
  out.wait = per and calls * per or nil
  if not (out.units and out.short and out.perStep > 0 and out.wait) then return nil end
  return out
end
M._hpBar152 = hpBar152

-- expBar152 (Gold / Silver / Crystal / Polished): AnimateExpBar's fill speed
-- -- .LoopBarAnimation starts each run at `ld d, n` frames a pixel, two pixels
-- per value, `dec d` down to the `ld d, m` floor (3, 3, 2, 2, 1, 1, ...)
local function expBar152(x)
  local l = sym(x, "AnimateExpBar.LoopBarAnimation")
  if not l then return nil end
  local start, floor
  local ops = H.decode(x, l.bank, l.address, 60, true)
  for i, o in ipairs(ops) do
    if o.op == 0x16 and not start then start = o.b1
    elseif o.op == 0x16 and start and i > 2 and ops[i - 1].op == 0x20 and ops[i - 2].op == 0x15 then floor = o.b1 break end
  end
  if not (start and floor) then return nil end
  return { start = start, floor = floor, perValue = 2 }
end
M._expBar152 = expBar152

function M.register(T)
  T.readers.expBar152 = expBar152
  T.readers.hpBar152 = hpBar152
  T.readers.startMenuPrism152 = startMenuPrism152
  T.readers.packPockets152 = packPockets152
  T.readers.packScreen152 = packScreen152
  T.readers.packList152 = packList152
end

return M
