-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 155: SCREENS RUN FROM THE PLAYER'S ROM (field.gen2RomTables).
--
-- The r152 method: the import runs the cartridge's own drawing routines in
-- src/core/Sm83Lite133.lua (the machine of src/import/Gen2Parity153.lua) on
-- invented values and keeps what they leave in the tile map, the attribute
-- map, VRAM and the palettes.  Cells that change between two invented runs
-- are the app's to fill (names, numbers); the rest is the screen's chrome,
-- drawn by the app tile for tile.
--
--   snap shape   tm / at   20 x 18 tile ids and CGB attributes (hex)
--                tiles     tile id (+256 for VRAM bank 1) -> pool index
--                pool      2bpp tiles (hex), shared by every snap of a reader
--                pals      the 8 BG palettes the layout wrote (r, g, b 0-255)
--
-- stats155 (Gold / Silver / Crystal / Prism): the party STATS screen.
--   StatsScreen_LoadFont, GetBaseData, StatsScreen_InitUpperHalf and, per
--   page, the page loader (Crystal / Prism StatsScreen_LoadGFX with the page
--   in the flags byte; Gold / Silver StatsScreen_LoadPage) on an invented
--   mon in wTempMon (wMonType = TEMPMON).  The flags byte is read off
--   StatsScreen_LoadPage (its `ld hl, n` / `res 4, [hl]`).  Pages:
--     pages[k] = snap (k = 1 pink, 2 green, 3 blue), with the dynamic cells
--     (two invented mons differ there) masked to what lies under them.
--     dyn[k]  = the masked cells (0-359) per page.
--   The front pic's cells (StatsScreen_PlaceFrontpic, 7 x 7 at 0,0) are the
--   app's: the pic is per species.
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set; party_struct offsets (pret's constants) are listed where
-- the invented mon is written.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function hex(bytes)
  local out = {}
  for i = 1, #bytes do out[i] = string.format("%02x", bytes[i] % 256) end
  return table.concat(out)
end
M._hex = hex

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
M._ramSym = ramSym

local function ram(x, ...) local s = ramSym(x, ...) return s and s.address end

local function bases(x)
  local tm = ram(x, "wTilemap", "wTileMap")
  local at = ram(x, "wAttrmap", "wAttrMap")
  if tm and not at and x.version == "prism" then at = tm + 0x939 end
  return tm, at
end
M._bases = bases

local function call(cpu, s, cap)
  if not s then return nil, "no symbol" end
  cpu.sp = cpu.top153
  return cpu:call(s.address < 0x4000 and 1 or s.bank, s.address, cap or 400000)
end
M._call = call

-- the machine with the standard font in VRAM (it is resident whenever a
-- menu opens)
local function boot(x, mem, noFont)
  local cgb = ramSym(x, "hCGB")
  if cgb then mem[cgb.address] = 1 end
  mem[0xFF40] = 0 -- LCD off: copies go straight to VRAM
  local cpu = require("src.import.Gen2Parity153")._machine(x, mem)
  cpu.sp = cpu.top153
  -- sound is the app's: the cries and the music engine return at once
  for _, n in ipairs({ "PlayMonCry", "PlayMonCry2", "_PlayMonCry", "PlayCry", "PlayMusic", "PlaySFX", "WaitSFX",
      "HDMATransferAttrmapToWRAMBank3", "HDMATransferTilemapToWRAMBank3", "WaitDMATransfer",
      "HDMATransferAttrMapToWRAMBank3", "HDMATransferTileMapToWRAMBank3", "DoHBlankHDMATransfer_toBGMap",
      "HDMAHBlankTransferAttrMap_DuringDI", "HDMAHBlankTransferTileMap_DuringDI", "PrintLetterDelay" }) do
    local s = sym(x, n)
    if s and s.address < 0x4000 then cpu.hooks[s.address] = function(c) c.pc = c:pop() end
    elseif s then cpu.bankHooks[s.bank * 65536 + s.address] = function(c) c.pc = c:pop() end end
  end
  if not noFont then
    for _, n in ipairs({ "LoadStandardFont", "LoadFontsExtra" }) do
      local s = sym(x, n)
      if s then call(cpu, s, 400000) end
    end
  end
  return cpu
end
M._boot = boot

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

-- the palettes the layout wrote (wBGPals1 in WRAM bank 5 on Crystal, bank 1
-- on Gold / Silver; Prism's layouts write $D000 of bank 5)
local function palettes(x, cpu, mem, obj)
  local cands = {}
  local s1 = ramSym(x, "wBGPals1")
  if s1 then cands[#cands + 1] = { cpu.wramBank(5), s1.address } cands[#cands + 1] = { mem, s1.address } end
  cands[#cands + 1] = { cpu.wramBank(5), 0xD000 }
  local s2 = ramSym(x, "wBGPals")
  if s2 then cands[#cands + 1] = { cpu.wramBank(5), s2.address } cands[#cands + 1] = { mem, s2.address } end
  for _, c in ipairs(cands) do
    local src, at0 = c[1], c[2] + (obj and 64 or 0)
    local any = false
    for i = 0, 63 do if (src[c[2] + i] or 0) ~= 0 then any = true break end end
    if any then
      local pals = {}
      for i = 0, 31 do
        local lo, hi = src[at0 + i * 2] or 0, src[at0 + i * 2 + 1] or 0
        local v = lo + hi * 256
        pals[#pals + 1] = { math.floor((v % 32) * 255 / 31), math.floor((math.floor(v / 32) % 32) * 255 / 31),
          math.floor((math.floor(v / 1024) % 32) * 255 / 31) }
      end
      return pals
    end
  end
  return nil
end
M._palettes = palettes

-- a pool shared by the snaps of one reader
local function newPool()
  local P = { pool = {}, idx = {}, tiles = {} }
  function P.keep(cpu, t, a)
    local key = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
    local bb, any = tileBytes(cpu, t, key >= 256)
    if not any then return nil end
    local h = hex(bb)
    if not P.idx[h] then P.pool[#P.pool + 1] = h P.idx[h] = #P.pool end
    return key, P.idx[h]
  end
  return P
end
M._newPool = newPool

-- the screen as it stands: tm / at hex, its own tile table, the palettes.
-- `mask` (cell -> tile id) replaces cells; the tile under a masked cell is
-- still kept (it is what the app draws there before its text).
local function snap(x, cpu, mem, P, mask, extraTiles)
  local tmB, atB = bases(x)
  local tm, at, tiles = {}, {}, {}
  for i = 0, 359 do
    local t, a = mem[tmB + i] or 0, mem[atB + i] or 0
    if mask and mask[i] then t = mask[i] end
    tm[i + 1], at[i + 1] = t, a
    local key, idx = P.keep(cpu, t, a)
    if key then tiles[key] = idx end
  end
  for _, t in ipairs(extraTiles or {}) do
    local key, idx = P.keep(cpu, t % 256, t >= 256 and 8 or 0)
    if key then tiles[key] = idx end
  end
  return { tm = hex(tm), at = hex(at), tiles = tiles, pals = palettes(x, cpu, mem) }
end
M._snap = snap

local function cells(mem, tmB)
  local o = {}
  for i = 0, 359 do o[i] = mem[tmB + i] or 0 end
  return o
end

-- ------------------------------------------------------------ stats155
-- an invented party_struct (pret's offsets: species 0, item 1, moves 2-5,
-- ID 6, exp 8, stat exp 11, DVs 21, PP 23, happiness 27, pokerus 28,
-- caught 29, level 31, status 32, HP 34, max HP 36, stats 38..47)
local function monBytes(m)
  local b = {}
  for i = 0, 47 do b[i] = 0 end
  b[0], b[1] = m.species, m.item or 0
  for k = 1, 4 do b[1 + k] = (m.moves or {})[k] or 0 b[22 + k] = (m.pp or {})[k] or 0 end
  b[6], b[7] = math.floor((m.id or 0) / 256) % 256, (m.id or 0) % 256
  local e = m.exp or 0
  b[8], b[9], b[10] = math.floor(e / 65536) % 256, math.floor(e / 256) % 256, e % 256
  b[21], b[22] = m.dv1 or 0, m.dv2 or 0
  b[27], b[28] = m.happy or 70, m.pkrs or 0
  b[31], b[32] = m.level or 5, m.status or 0
  local function w(o, v) b[o], b[o + 1] = math.floor(v / 256) % 256, v % 256 end
  w(34, m.hp or 20) w(36, m.maxhp or 20)
  for k, v in ipairs(m.stats or { 10, 10, 10, 10, 10 }) do w(36 + k * 2, v) end
  return b
end
M._monBytes = monBytes

-- the flags byte: StatsScreen_LoadPage's `ld hl, n` before `res`/`set` (CB)
local function statsFlags(x)
  local lp = sym(x, "StatsScreen_LoadPage")
  if not lp then return nil end
  local ops = H.decode(x, lp.bank, lp.address, 20, true)
  for i, o in ipairs(ops) do
    if o.op == 0x21 and ops[i + 1] and ops[i + 1].op == 0xCB then return o.w end
    if o.op == 0xFA and o.w >= 0xC000 then return o.w end
  end
  return nil
end

-- a one-shot entry hook: records the registers the first time `s` is
-- entered, then lets the instruction run
local function onEntry(cpu, s, rec)
  if not s then return end
  local hk, key = cpu.hooks, s.address
  if s.address >= 0x4000 then hk, key = cpu.bankHooks, s.bank * 65536 + s.address end
  hk[key] = function(c)
    hk[key] = nil
    rec({ h = c.h, l = c.l, d = c.d, e = c.e, b = c.b, c = c.c })
  end
end

-- the routine StatsScreen_WaitAnim runs once a frame: SetUpPokeAnim, else
-- (Prism) the farcall in StatsScreen_WaitAnim
local function animRoutine(x)
  local s = sym(x, "SetUpPokeAnim")
  if s then return s end
  local w = sym(x, "StatsScreen_WaitAnim")
  if not w then return nil end
  for _, o in ipairs(H.decode(x, w.bank, w.address, 16, true)) do
    if o.op == 0xCF and o.farAddr then return { bank = o.farBank % 128, address = o.farAddr } end
  end
  return nil
end

local function stats155(x)
  if x.version == "polishedcrystal" then return nil end
  local tmB, atB = bases(x)
  local tempMon = ram(x, "wTempMon", "wTempMonSpecies")
  local monType = ram(x, "wMonType")
  local curPS = ram(x, "wCurPartySpecies")
  local curSp = ram(x, "wCurSpecies") or (monType and monType + 1)
  local otAt = ram(x, "wBufferMonOT")
  local nickAt = ram(x, "wBufferMonNickname") or (otAt and otAt - 11)
  local font, base, upper = sym(x, "StatsScreen_LoadFont"), sym(x, "GetBaseData"), sym(x, "StatsScreen_InitUpperHalf")
  local gfx = sym(x, "StatsScreen_LoadGFX")
  local hpBar, expBar = sym(x, "DrawBattleHPBar"), sym(x, "PlaceExpBar")
  local setHP = sym(x, "SetHPPal")
  local flags = gfx and statsFlags(x)
  -- Gold / Silver: the page loaders are StatsScreen_LoadPageJumptable's words
  -- (StatsScreen_JumpToLoadPageFunction indexes it with b = page - 1)
  local jt = not gfx and sym(x, "StatsScreen_LoadPageJumptable")
  if not (tmB and atB and tempMon and monType and curPS and curSp and otAt and nickAt and font and base and upper and (flags or jt)) then
    return { error = "symbols" }
  end
  local O = x.opts155 or {}
  local rec = {}
  local function run(m, page, noPic)
    local mem = {}
    local b = m.raw or monBytes(m)
    for i = 0, 47 do mem[tempMon + i] = b[i] end
    mem[curPS], mem[curSp], mem[monType] = b[0], b[0], 3
    for k = 0, 10 do mem[nickAt + k] = (m.nick or {})[k + 1] or 0x50 end
    for k = 0, 10 do mem[otAt + k] = (m.ot or {})[k + 1] or 0x50 end
    local cpu = boot(x, mem)
    -- SetHPPal runs: the HP bar's colour is the stats screen's palette 0
    if setHP and setHP.address < 0x4000 then cpu.hooks[setHP.address] = nil end
    local ok, why = call(cpu, font)
    if not ok then return nil, "font " .. tostring(why) end
    ok, why = call(cpu, base)
    if not ok then return nil, "base " .. tostring(why) end
    ok, why = call(cpu, upper, 2000000)
    if not ok then return nil, "upper " .. tostring(why) end
    if flags then mem[flags] = page + ((page == 1 and not noPic) and 0x10 or 0) end
    if m.watch then
      onEntry(cpu, hpBar, function(r) rec.hp = rec.hp or r end)
      onEntry(cpu, expBar, function(r) rec.exp = rec.exp or r end)
    end
    if gfx then
      ok, why = call(cpu, gfx, 4000000)
    else
      local fn = word(x, jt.bank, jt.address + (page - 1) * 2)
      if not fn then return nil, "page table" end
      -- (StatsScreen_JumpToLoadPageFunction's registers: c = the page)
      cpu.b, cpu.c = 0, page
      ok, why = call(cpu, { bank = jt.bank, address = fn }, 4000000)
    end
    if not ok then return nil, "page " .. tostring(why) end
    -- (test kits) the pic: SetUpPokeAnim once a frame until it sets carry
    if x.ref155 and page == 1 and not noPic then
      local anim = animRoutine(x)
      local frames, log = 0, {}
      if anim then
        local last
        for f = 1, 900 do
          local okA, whyA = call(cpu, anim, 400000)
          if not okA then cpu.animWhy155 = whyA break end
          local cur = {}
          for r = 0, 6 do for c = 0, 6 do cur[#cur + 1] = string.format("%02x", mem[tmB + r * 20 + c] or 0) end end
          cur = table.concat(cur)
          if cur ~= last then log[#log + 1] = { f, cur } last = cur end
          frames = f
          if cpu.fc and f > 1 then break end
        end
      end
      cpu.animFrames155, cpu.animLog155 = frames, log
    end
    return cpu, mem
  end
  local function enc(str)
    if not str then return nil end
    local o = {}
    for ch in str:gmatch(".") do
      local c = ch:byte()
      if ch:match("%u") then o[#o + 1] = 0x80 + c - 65
      elseif ch:match("%l") then o[#o + 1] = 0xA0 + c - 97
      elseif ch:match("%d") then o[#o + 1] = 0xF6 + c - 48
      else o[#o + 1] = 0x7F end
    end
    return o
  end
  -- three invented mons: A, B (another species, shiny, poisoned, an item,
  -- one move, level 99), C (A, but female, Pokerus, other ID)
  local A = { species = 155, level = 30, exp = 21760, id = 45799, dv1 = 0xAB, dv2 = 0xCD,
    moves = { 1, 2, 3, 4 }, pp = { 35, 25, 10, 15 }, hp = 67, maxhp = 67, stats = { 37, 35, 44, 38, 45 },
    nick = { 0x80, 0x80, 0x80 }, ot = { 0x82, 0x83 }, watch = true }
  local B = { species = 1, level = 99, exp = 900000, id = 1234, dv1 = 0xAA, dv2 = 0xAA, item = 1, status = 8,
    moves = { 33 }, pp = { 5 }, hp = 3, maxhp = 300, stats = { 199, 188, 177, 166, 155 },
    nick = { 0x81, 0x82, 0x83, 0x84, 0x85, 0x86, 0x87, 0x88, 0x89, 0x8A }, ot = { 0x84, 0x85, 0x86, 0x87, 0x88, 0x89, 0x8A } }
  local C = {}
  for k, v in pairs(A) do C[k] = v end
  C.watch, C.dv1, C.pkrs, C.id, C.item = nil, 0x0D, 0x11, 7, 2
  local D = { species = 4, level = 7, exp = 123457, id = 60001, dv1 = 0x57, dv2 = 0x31, item = 3,
    moves = { 5, 6, 7, 8 }, pp = { 1, 2, 3, 4 }, hp = 1, maxhp = 1, stats = { 1, 2, 3, 4, 6 },
    nick = { 0x8C, 0x8D }, ot = { 0x8E, 0x8F, 0x90, 0x91, 0x92, 0x93, 0x94 } }
  if O.mon then
    -- (test kits) mon A from a dumped party_struct
    local mb = {}
    for i = 0, 47 do mb[i] = tonumber(O.mon:sub(i * 2 + 1, i * 2 + 2), 16) or 0 end
    A.raw = mb
  end
  A.nick = enc(O.nick) or A.nick
  A.ot = enc(O.ot) or A.ot
  C.nick, C.ot = A.nick, A.ot
  if A.raw then
    C.raw = {}
    for i = 0, 47 do C.raw[i] = A.raw[i] end
    C.raw[1], C.raw[6], C.raw[7], C.raw[21], C.raw[28] = 2, 0, 7, 0x0D, 0x11
  end
  local P = newPool()
  local out = { pages = {}, dyn = {}, ref = x.ref155 and {} or nil }
  local nPages = x.version == "prism" and 4 or 3
  for page = 1, nPages do
    local cA, mA = run(A, page)
    if not cA then return { error = mA } end
    local cB, mB = run(B, page)
    if not cB then return { error = mB } end
    local cC, mC = run(C, page)
    if not cC then return { error = mC } end
    local cD, mD = run(D, page)
    if not cD then return { error = mD } end
    local a, bb, cc, dd = cells(mA, tmB), cells(mB, tmB), cells(mC, tmB), cells(mD, tmB)
    if page == 4 then
      -- Prism's fourth page: only when it draws something the third did not
      local same = true
      local t3 = out.pages[3] and out.pages[3].tm
      local cur = {}
      for i = 0, 359 do cur[i + 1] = a[i] end
      if t3 and hex(cur) ~= t3 then same = false end
      if same then break end
    end
    local mask, dyn = {}, {}
    for i = 0, 359 do
      local r, c = math.floor(i / 20), i % 20
      if (r < 7 and c < 7) or a[i] ~= bb[i] or a[i] ~= cc[i] or a[i] ~= dd[i] then mask[i] = 0x7F dyn[#dyn + 1] = i end
    end
    out.pages[page] = snap(x, cA, mA, P, mask)
    out.dyn[page] = dyn
    if page == 1 then
      -- the glyphs the header / pink page place by code: the gender signs
      -- (A male, C female), the shiny mark (B), the Pokerus line (C, the
      -- row where A prints its status)
      local function find(t, other, r0, r1)
        for i = r0 * 20, r1 * 20 + 19 do if t[i] ~= other[i] and t[i] ~= 0x7F and t[i] ~= 0 then return i, t[i] end end
      end
      local gi, male = find(a, cc, 0, 0)
      local _, female = find(cc, a, 0, 0)
      local si, shiny = nil, nil
      for i = 0, 19 do if bb[i] ~= a[i] and bb[i] ~= 0 and a[i] == 0 and dd[i] == 0 and cc[i] == 0 then si, shiny = i, bb[i] end end
      local pi = find(cc, a, 8, 17)
      local prow
      if pi then
        local r = math.floor(pi / 20)
        local o = {}
        for c = 0, 19 do o[c + 1] = cc[r * 20 + c] end
        prow = { row = r, hex = hex(o) }
        for c = 0, 19 do
          local key, idx = P.keep(cC, cc[r * 20 + c], mC[atB + r * 20 + c] or 0)
          if key then out.pages[1].tiles[key] = idx end
        end
      end
      for _, t in ipairs({ male or 0, female or 0, shiny or 0 }) do
        local key, idx = P.keep(cC, t, 0)
        if key then out.pages[1].tiles[key] = idx end
        key, idx = P.keep(cB, t, 0)
        if key then out.pages[1].tiles[key] = idx end
      end
      out.glyphs = { genderCell = gi, male = male, female = female, shinyCell = si, shiny = shiny, pkrs = prow }
      -- r156: a cured Pokerus (strain set, no days left): the cell and glyph
      -- the page adds for A with its Pokerus byte cured
      do
        local E = {}
        for k2, v2 in pairs(A) do E[k2] = v2 end
        E.watch = nil
        if A.raw then E.raw = {} for i = 0, 47 do E.raw[i] = A.raw[i] end E.raw[28] = 0x10 else E.pkrs = 0x10 end
        local cE, mE = run(E, page)
        if cE then
          for i = 0, 359 do
            local v = mE[tmB + i] or 0
            if v ~= a[i] and not (math.floor(i / 20) < 7 and i % 20 < 7) then
              out.glyphs.cured = { cell = i, code = v }
              local key, idx = P.keep(cE, v, mE[atB + i] or 0)
              if key then out.pages[1].tiles[key] = idx end
              break
            end
          end
        end
      end
    end
    if x.ref155 then
      out.ref[page] = snap(x, cA, mA, P)
      local function th(t) local o = {} for i = 0, 359 do o[i + 1] = t[i] end return hex(o) end
      out.refB = out.refB or {} out.refC = out.refC or {} out.refD = out.refD or {}
      out.refB[page], out.refC[page], out.refD[page] = th(bb), th(cc), th(dd)
      if page == 1 then out.animFrames, out.animLog, out.animWhy = cA.animFrames155, cA.animLog155, cA.animWhy155 end
    end
  end
  -- the bars.  HP: page 1 run for max HP 8n and every HP 0..8n (n = the
  -- bar's tiles, counted on a full bar), the cells that change kept per
  -- pixel count.  Exp: PlaceExpBar (b pixels, right end at hl) run for 0..
  -- 8 x its tiles, the cells it writes kept.
  local function variant(hp, maxhp)
    local m = {}
    for k, v in pairs(A) do m[k] = v end
    m.raw, m.watch, m.hp, m.maxhp = nil, nil, hp, maxhp
    return run(m, 1, true)
  end
  do
    local cF, mF = variant(64, 64)
    local cE, mE = variant(1, 64)
    if cF and cE then
      local r0, c0, c1
      for i = 0, 359 do
        if (mF[tmB + i] or 0) ~= (mE[tmB + i] or 0) and i >= 160 then
          local r = math.floor(i / 20)
          if not r0 then r0 = r end
          if r == r0 then c0 = c0 or i % 20 c1 = i % 20 end
        end
      end
      if r0 then
        local full = mF[tmB + r0 * 20 + c0]
        local n = 0
        for c = c0, c1 do if mF[tmB + r0 * 20 + c] == full then n = n + 1 end end
        local lo = math.max(0, c0 - 2)
        local rows = {}
        for p = 0, n * 8 do
          local cV, mV = variant(p, n * 8)
          if not cV then break end
          local row = {}
          for c = lo, c1 + 1 do
            local i = r0 * 20 + c
            row[#row + 1] = mV[tmB + i] or 0x7F
            local key, idx = P.keep(cV, mV[tmB + i] or 0, mV[atB + i] or 0)
            if key then out.pages[1].tiles[key] = idx end
          end
          rows[p] = hex(row)
        end
        out.hp = { cell = r0 * 20 + lo, tiles = n, rows = rows }
      end
    end
  end
  local cpu, mem = run(A, 1, true)
  if cpu and rec.exp then
    local r = rec.exp
    local at0 = r.h * 256 + r.l
    local rowBase = tmB + math.floor((at0 - tmB) / 20) * 20
    local raw, first, last = {}, nil, nil
    for p = 0, 88 do
      for i = 0, 359 do mem[tmB + i] = 0x7F end
      cpu.h, cpu.l, cpu.b = r.h, r.l, p
      if not call(cpu, expBar, 20000) then break end
      local row = {}
      for c = 0, 19 do
        row[c] = mem[rowBase + c] or 0x7F
        if row[c] ~= 0x7F then first = math.min(first or c, c) last = math.max(last or c, c) end
      end
      raw[p] = row
      if p > 8 then
        local same = true
        for c = 0, 19 do if row[c] ~= raw[p - 1][c] then same = false break end end
        if same then raw[p] = nil break end
      end
    end
    if first then
      local rows = {}
      for p, row in pairs(raw) do
        local o = {}
        for c = first, last do
          o[#o + 1] = row[c]
          local key, idx = P.keep(cpu, row[c], mem[atB + rowBase - tmB + c] or 0)
          if key then out.pages[1].tiles[key] = idx end
        end
        rows[p] = hex(o)
      end
      local maxP = 0
      for p in pairs(rows) do maxP = math.max(maxP, p) end
      out.exp = { cell = rowBase - tmB + first, rows = rows, max = maxP }
    end
  end
  -- the HP colours: palette entries that change between a full, a half and a
  -- low bar (SetHPPal's thirds), as { index (1-32), r, g, b }
  do
    local function palsAt(hp)
      local m = {}
      for k, v in pairs(A) do m[k] = v end
      m.raw, m.watch, m.hp, m.maxhp = nil, nil, hp, 48
      local c2, m2 = run(m, 1, true)
      return c2 and palettes(x, c2, m2)
    end
    local g, y, rd = palsAt(48), palsAt(20), palsAt(5)
    if g and y and rd then
      local hpPals = { {}, {}, {} }
      for i = 1, 32 do
        local a1, b1, c1 = g[i], y[i], rd[i]
        if a1[1] ~= c1[1] or a1[2] ~= c1[2] or a1[3] ~= c1[3] or a1[1] ~= b1[1] or a1[2] ~= b1[2] or a1[3] ~= b1[3] then
          hpPals[1][#hpPals[1] + 1] = { i, a1[1], a1[2], a1[3] }
          hpPals[2][#hpPals[2] + 1] = { i, b1[1], b1[2], b1[3] }
          hpPals[3][#hpPals[3] + 1] = { i, c1[1], c1[2], c1[3] }
        end
      end
      out.hpPals = hpPals
    end
  end
  -- the HP numbers' "/" (fixed in the chrome, the row under the bar)
  if out.hp then
    local r = math.floor(out.hp.cell / 20) + 1
    local tm = out.pages[1].tm
    for c = 0, 19 do
      local t = tonumber(tm:sub((r * 20 + c) * 2 + 1, (r * 20 + c) * 2 + 2), 16)
      if t and t ~= 0x7F and t ~= 0 and c < 12 then out.hpSlash = r * 20 + c break end
    end
  end
  -- the type names as this cartridge spells them (TypeNames), by the
  -- upper-case name the app keys types on
  do
    local names, differs = {}, false
    local tn = sym(x, "TypeNames")
    local okC, cm = pcall(x.readSourceTable, x, "charmap")
    for i = 0, 27 do
      local okI, id = pcall(x.gen2TypeName, x, i)
      local a = tn and word(x, tn.bank, tn.address + i * 2)
      if okI and type(id) == "string" and a and a >= 0x4000 then
        local o = {}
        for k = 0, 13 do
          local c = byte(x, tn.bank, a + k)
          if not c or c == 0x50 then break end
          local okG, g = pcall(x.textGlyph, x, okC and cm or nil, c)
          o[#o + 1] = okG and g or "?"
        end
        local str = table.concat(o)
        if str ~= "" and not str:find("[{<?]") then
          names[id] = str
          if str ~= id then differs = true end
        end
      end
    end
    if differs then out.typeNames = names end
  end
  -- the number the header prints (No. at 10,0): Gold / Silver / Crystal
  -- print wBaseDexNo; Prism hands it to a farcall that leaves the number
  -- PrintNum prints (`ld de, n` before the call).  That farcall is run per
  -- species, kept only when some species differs.
  do
    local ops = H.decode(x, upper.bank, upper.address, 30, true)
    local far, src, ins = nil, nil, {}
    for i, o in ipairs(ops) do
      if o.op == 0xEA and not far then ins[#ins + 1] = o.w end
      if o.op == 0xCF and o.farAddr and not far then far = { bank = o.farBank % 128, address = o.farAddr } end
      if o.op == 0x11 and far and not src then src = o.w end
      if o.op == 0xCD and src then break end
    end
    if far and src and #ins > 0 then
      local nums, differs = {}, false
      for sp = 1, 251 do
        local m2 = {}
        for _, a in ipairs(ins) do m2[a] = sp end
        local c2 = boot(x, m2, true)
        if call(c2, far, 200000) then
          nums[sp] = m2[src] or sp
          if nums[sp] ~= sp then differs = true end
        end
      end
      if differs then out.dexNo = nums end
    end
  end
  -- the menu animation's hold between its play and idle scripts:
  -- PokeAnim_SetWait's `ld a, n` (one frame for SetWait, n for Wait, one for
  -- Extra -- the r155 kit's frame log of the run shows the same)
  do
    local sw = sym(x, "PokeAnim_SetWait")
    if sw then
      for _, o in ipairs(H.decode(x, sw.bank, sw.address, 3, true)) do
        if o.op == 0x3E then out.animWait = o.b1 break end
      end
    end
  end
  -- the pic's facing: StatsScreen_PlaceFrontpic run for a healthy and a
  -- fainted A (the animated path mirrors through wBoxAlignment on Crystal);
  -- the first frame that puts tiles in the well says which way they run
  do
    local anim = animRoutine(x)
    local function facing(hp)
      local m = {}
      for k, v in pairs(A) do m[k] = v end
      m.raw, m.watch, m.hp, m.maxhp = nil, nil, hp, 48
      local c2, m2 = run(m, 1)
      if not c2 then return nil end
      for _ = 1, 30 do
        local t0, t6 = m2[tmB + 6 * 20] or 0, m2[tmB + 6 * 20 + 6] or 0
        -- (the pic's own tiles: below the font, and not yet the cleared map)
        if t0 ~= t6 and t0 < 0x60 and t6 < 0x60 then
          local a0 = m2[atB + 6 * 20] or 0
          return (t0 > t6) ~= (math.floor(a0 / 32) % 2 == 1)
        end
        if not (anim and call(c2, anim, 400000)) then break end
      end
      return nil
    end
    out.picMirror = facing(48)
    out.picMirrorFainted = facing(0)
    -- the frames the menu script spends before the pic shows (CryNoWait,
    -- Setup): SetUpPokeAnim calls until the well first holds the pic
    if anim then
      local m = {}
      for k, v in pairs(A) do m[k] = v end
      m.raw, m.watch, m.hp, m.maxhp = nil, nil, 48, 48
      local c2, m2 = run(m, 1)
      if c2 then
        for f = 1, 12 do
          if not call(c2, anim, 400000) then break end
          local t0, t6 = m2[tmB + 6 * 20] or 0, m2[tmB + 6 * 20 + 6] or 0
          if t0 ~= t6 and t0 < 0x60 and t6 < 0x60 then out.animLead = f - 1 break end
        end
      end
    end
  end
  out.pool = P.pool
  return out
end
M._stats155 = stats155

-- ------------------------------------------------------------ dexEntry155
-- dexEntry155 (Gold / Silver / Crystal / Prism): the Pokedex entry page.
--   Pokedex_LoadGFX, then DrawDexEntryScreenRightEdge (InitPokedex's: the
--   frame's right edge is written one BG column past the screen -- column
--   20 -- and the whole dex scrolls by hSCX), then Pokedex_LoadSelectedMonTiles
--   and Pokedex_InitDexEntryScreen for an invented listing (wPokedexOrder[0]
--   = the species, seen and caught).  Three runs (two species caught, one
--   seen only) give the mon's cells.
--     page   snap (cols 0-19), dyn = the mon's cells
--     edge   { tm, at } of BG column 20 (18 cells)
--     scx    InitMainScreen's `ld a, n / ldh [hSCX], a`
--     foot   species index -> the four footprint tiles (2bpp hex), from
--            Pokedex_LoadAnyFootprint run for every species; footCell = where
--            Pokedex_DrawFootprint puts them
--     page2  the second text page's rows (Pokedex_Page) for the same run
local function selRam(x)
  local g = sym(x, "Pokedex_GetSelectedMon")
  if not g then return nil end
  local cur, scroll, order
  for _, o in ipairs(H.decode(x, g.bank, g.address, 16, true)) do
    if o.op == 0xFA and not cur then cur = o.w
    elseif o.op == 0x21 and not scroll then scroll = o.w
    elseif o.op == 0x21 and scroll and not order then order = o.w end
    if o.op == 0xC9 then break end
  end
  return cur, scroll, order
end

local function setBit(mem, base, n)
  local i = n - 1
  local a = base + math.floor(i / 8)
  mem[a] = (mem[a] or 0) + ((math.floor((mem[a] or 0) / 2 ^ (i % 8)) % 2 == 0) and 2 ^ (i % 8) or 0)
end

local function dexEntry155(x)
  if x.version == "polishedcrystal" then return nil end
  local tmB, atB = bases(x)
  local ldGfx, edge = sym(x, "Pokedex_LoadGFX"), sym(x, "DrawDexEntryScreenRightEdge")
  local selTiles, init = sym(x, "Pokedex_LoadSelectedMonTiles"), sym(x, "Pokedex_InitDexEntryScreen")
  local anyFoot, pageFn = sym(x, "Pokedex_LoadAnyFootprint"), sym(x, "Pokedex_Page")
  local seen, caught = ram(x, "wPokedexSeen"), ram(x, "wPokedexCaught")
  local cur, scroll, order = selRam(x)
  if not (tmB and atB and ldGfx and edge and selTiles and init and seen and caught and cur and scroll and order) then
    return { error = "symbols" }
  end
  local scx
  do
    local im = sym(x, "Pokedex_InitMainScreen")
    local hs = ram(x, "hSCX")
    hs = hs and hs % 256
    if im then
      local ops = H.decode(x, im.bank, im.address, 80, true)
      for i, o in ipairs(ops) do
        if o.op == 0x3E and ops[i + 1] and ops[i + 1].op == 0xE0 and (ops[i + 1].b1 == 0x43 or ops[i + 1].b1 == hs) then scx = o.b1 break end
      end
    end
  end
  local function run(species, isCaught, page2)
    local mem = {}
    setBit(mem, seen, species)
    if isCaught then setBit(mem, caught, species) end
    mem[order], mem[cur], mem[scroll] = species, 0, 0
    local cpu = boot(x, mem)
    local ok, why = call(cpu, ldGfx, 2000000)
    if not ok then return nil, "gfx " .. tostring(why) end
    ok, why = call(cpu, edge, 200000)
    if not ok then return nil, "edge " .. tostring(why) end
    local e1, e2 = {}, {}
    for r = 0, 17 do e1[r + 1] = mem[tmB + r * 20 + 19] or 0 e2[r + 1] = mem[atB + r * 20 + 19] or 0 end
    ok, why = call(cpu, selTiles, 2000000)
    if not ok then return nil, "pic " .. tostring(why) end
    ok, why = call(cpu, init, 4000000)
    if not ok then return nil, "init " .. tostring(why) end
    if page2 and pageFn then
      ok, why = call(cpu, pageFn, 4000000)
      if not ok then return nil, "page " .. tostring(why) end
    end
    return cpu, mem, e1, e2
  end
  local O = x.opts155 or {}
  local spA = tonumber(O.species) or 152
  local spB = spA == 4 and 7 or 4
  local P = newPool()
  local out = {}
  local cA, mA, e1, e2 = run(spA, true)
  if not cA then return { error = mA } end
  local cB, mB = run(spB, true)
  if not cB then return { error = mB } end
  local cC, mC = run(spA, false)
  if not cC then return { error = mC } end
  local spD = (spA == 25 or spB == 25) and 39 or 25
  local cD, mD = run(spD, true)
  if not cD then return { error = mD } end
  local a, b, c, d = cells(mA, tmB), cells(mB, tmB), cells(mC, tmB), cells(mD, tmB)
  -- the pic's 7 x 7 (Pokedex_PlaceFrontpicTopLeftCorner's `hlcoord`) and the
  -- footprint's 2 x 2 are per species whatever their tile ids
  local force = {}
  do
    local pf = sym(x, "Pokedex_PlaceFrontpicTopLeftCorner")
    local pc
    if pf then for _, o in ipairs(H.decode(x, pf.bank, pf.address, 2, true)) do if o.op == 0x21 then pc = o.w - tmB end end end
    if pc then for r = 0, 6 do for k = 0, 6 do force[pc + r * 20 + k] = true end end end
    -- (the four cells Pokedex_DrawFootprint writes, run on a blank map)
    local df = sym(x, "Pokedex_DrawFootprint")
    if df then
      local m = {}
      for i = 0, 359 do m[tmB + i] = 0x7F end
      local c0 = boot(x, m, true)
      if call(c0, df, 2000) then
        for i = 0, 359 do if m[tmB + i] ~= 0x7F then force[i] = true end end
      end
    end
    out.picCell = pc
  end
  local mask, dyn = {}, {}
  for i = 0, 359 do
    if force[i] or a[i] ~= b[i] or a[i] ~= c[i] or a[i] ~= d[i] then mask[i] = 0x7F dyn[#dyn + 1] = i end
  end
  -- the pic's cells are the app's too (7 x 7 at Pokedex_PlaceFrontpicTopLeftCorner)
  -- the arrow cursor's cells (DexEntryScreen_ArrowCursorData: mask, count,
  -- then dwcoord per item) and Pokedex_MoveArrowCursor's glyph, run once
  local acd = sym(x, "DexEntryScreen_ArrowCursorData")
  local mv = sym(x, "Pokedex_MoveArrowCursor")
  if acd then
    local n = byte(x, acd.bank, acd.address + 1) or 0
    local cc = {}
    for k = 0, math.min(n, 8) - 1 do
      local w = word(x, acd.bank, acd.address + 2 + k * 2)
      if w then cc[#cc + 1] = w - tmB end
    end
    out.cursorCells = cc
  end
  local function placeCursor(cpu, mem)
    if not (acd and mv and out.cursorCells and out.cursorCells[1]) then return end
    local c0 = out.cursorCells[1]
    local before = mem[tmB + c0]
    cpu.d, cpu.e = math.floor(acd.address / 256), acd.address % 256
    call(cpu, mv, 200000)
    if mem[tmB + c0] ~= before then out.cursorCode = mem[tmB + c0] end
  end
  -- the page box (P.1 / P.2): the caught run's cells in rows 9-10 that the
  -- seen-only run leaves
  do
    local pcells = {}
    for i = 180, 219 do if i % 20 < 4 and a[i] ~= c[i] then pcells[#pcells + 1] = i end end
    local c2, m2 = run(spA, true, true)
    if #pcells > 0 and c2 then
      local p1, p2 = {}, {}
      for k, i in ipairs(pcells) do
        p1[k], p2[k] = a[i], m2[tmB + i]
        for _, cm in ipairs({ { cA, mA }, { c2, m2 } }) do
          local key, idx = P.keep(cm[1], cm[2][tmB + i] or 0, cm[2][atB + i] or 0)
          if key then out.pageTiles155 = true end
        end
      end
      out.pageTiles = { cells = pcells, p1, p2 }
    end
    out._c2, out._m2 = c2, m2
  end
  out.page = snap(x, cA, mA, P, mask)
  out.dyn = dyn
  for _, cm in ipairs({ { cA, mA }, { out._c2, out._m2 } }) do
    if cm[1] and out.pageTiles then
      for _, i in ipairs(out.pageTiles.cells) do
        local key, idx = P.keep(cm[1], cm[2][tmB + i] or 0, cm[2][atB + i] or 0)
        if key then out.page.tiles[key] = idx end
      end
    end
  end
  out._c2, out._m2, out.pageTiles155 = nil, nil, nil
  -- the cursor glyph Pokedex_MoveArrowCursor writes (run on the second
  -- species' page so the first's chrome keeps the bare row)
  placeCursor(cB, mB)
  if out.cursorCode then
    local c0 = out.cursorCells and out.cursorCells[1]
    local key, idx = P.keep(cB, out.cursorCode, c0 and mB[atB + c0] or 0)
    if key then out.page.tiles[key] = idx end
  end
  -- Prism prints metres and kilograms (layout.prismCharmap marks its text)
  local okL, pl = pcall(x.layout, x, "prismCharmap", 0)
  out.metric = okL and pl ~= 0 or nil
  out.edge = { tm = hex(e1), at = hex(e2) }
  for r = 1, 18 do
    local key, idx = P.keep(cA, e1[r], e2[r])
    if key then out.page.tiles[key] = idx end
  end
  out.scx = scx
  if x.ref155 then
    placeCursor(cA, mA)
    out.ref = snap(x, cA, mA, P)
    local c2, m2 = run(spA, true, true)
    if c2 then placeCursor(c2, m2) out.ref2 = snap(x, c2, m2, P) end
    -- (kits) the second species and the seen-only page
    out.refC = snap(x, cC, mC, P)
  end
  -- footprints: Pokedex_DrawFootprint's cell; Pokedex_LoadAnyFootprint run
  -- per species (a = species - 1) into the tiles DrawFootprint names
  -- (DrawFootprint run on a blank map: the four cells it writes, and the
  -- tile each gets -- Prism writes them in another order)
  local df = sym(x, "Pokedex_DrawFootprint")
  local fcell, ftiles
  if df then
    local m = {}
    for i = 0, 359 do m[tmB + i] = 0x7F end
    local c = boot(x, m, true)
    if call(c, df, 2000) then
      local cs = {}
      for i = 0, 359 do if m[tmB + i] ~= 0x7F then cs[#cs + 1] = i end end
      if #cs == 4 then
        fcell = cs[1]
        ftiles = { m[tmB + cs[1]], m[tmB + cs[2]], m[tmB + cs[3]], m[tmB + cs[4]] }
      end
    end
  end
  local ft = ftiles and ftiles[1]
  if anyFoot and fcell and ftiles then
    local foot = {}
    local nSp = tonumber(O.nSpecies) or 251
    local tsp = ram(x, "wTempSpecies")
    if not tsp then
      local g = sym(x, "Pokedex_GetSelectedMon")
      if g then for _, o in ipairs(H.decode(x, g.bank, g.address, 16, true)) do if o.op == 0xEA then tsp = o.w end end end
    end
    for sp = 1, tsp and nSp or 0 do
      local m = {}
      m[tsp] = sp
      local cpu = boot(x, m, true)
      cpu.a = sp - 1
      if call(cpu, anyFoot, 200000) then
        local parts = {}
        for k = 1, 4 do
          local bb = tileBytes(cpu, ftiles[k], false)
          parts[#parts + 1] = hex(bb)
        end
        foot[sp] = table.concat(parts)
      end
    end
    out.foot, out.footCell, out.footTile = foot, fcell, ft
  end
  out.pool = P.pool
  return out
end
M._dexEntry155 = dexEntry155

-- ------------------------------------------------------------ gearClock155
-- gearClock155 (Gold / Silver / Crystal / Polished): the Pokegear's clock
--   card.  Pokegear_LoadGFX then PokegearClock_Init (InitPokegearTilemap's
--   clock card, Pokegear_FinishTilemap's card icons, the "press a button"
--   line through PrintText) for invented times, days and card flags.
--     page   snap; dyn = the cells the time / day change
--     icons  { cells = {...}, on = {...}, off = {...} } per card bit 0-2
--            (wPokegearFlags; the icon's 2 x 2 with the card / without)
--     day / time   the first cell the day name / the time print to
local function gearClock155(x)
  if x.version == "prism" then return nil end
  local tmB, atB = bases(x)
  local ld, init = sym(x, "Pokegear_LoadGFX"), sym(x, "PokegearClock_Init")
  local flags, hh, mm, day = ram(x, "wPokegearFlags"), ram(x, "hHours"), ram(x, "hMinutes"), ram(x, "wCurDay")
  if not (tmB and atB and ld and init and flags and hh and mm and day) then return { error = "symbols" } end
  local sgb = sym(x, "GetSGBLayout")
  local layout
  do
    local pg = sym(x, "PokeGear")
    if pg and sgb then
      local ops = H.decode(x, pg.bank, pg.address, 200, true)
      for i, o in ipairs(ops) do
        if o.op == 0x06 and ops[i + 1] and ops[i + 1].op == 0xCD and ops[i + 1].w == sgb.address then layout = o.b1 break end
      end
    end
  end
  local function run(fl, h, m, d)
    local mem = {}
    mem[flags], mem[hh], mem[mm], mem[day] = fl, h, m, d
    local opt = ram(x, "wOptions")
    if opt then mem[opt] = 0x10 end -- NO_TEXT_SCROLL, as PokeGear sets
    local cpu = boot(x, mem)
    -- the weekday is the invented one (Polished reads it off the RTC)
    local gw = sym(x, "GetWeekday")
    if gw then
      local hk, key = cpu.hooks, gw.address
      if gw.address >= 0x4000 then hk, key = cpu.bankHooks, gw.bank * 65536 + gw.address end
      hk[key] = function(c) c.a = d c.pc = c:pop() end
    end
    local ok, why = call(cpu, ld, 4000000)
    if not ok then return nil, "gfx " .. tostring(why) end
    ok, why = call(cpu, init, 8000000)
    if not ok then return nil, "init " .. tostring(why) end
    -- PokeGear's own layout call (`ld b, n / call GetSGBLayout`)
    if layout then
      cpu.b = layout
      call(cpu, sgb, 400000)
    end
    return cpu, mem
  end
  local O = x.opts155 or {}
  local cA, mA = run(tonumber(O.flags) or 0x0F, tonumber(O.h) or 12, tonumber(O.m) or 34, tonumber(O.d) or 0)
  if not cA then return { error = mA } end
  local cB, mB = run(0x00, 1, 5, 3)
  if not cB then return { error = mB } end
  local cC, mC = run(0x0F, 23, 59, 6)
  if not cC then return { error = mC } end
  local a, b, c = cells(mA, tmB), cells(mB, tmB), cells(mC, tmB)
  local P = newPool()
  local mask, dyn = {}, {}
  local icons = {}
  for bitN = 0, 2 do
    local m = {}
    local cX, mX = run(2 ^ bitN, 12, 34, 0)
    if cX then
      local cl, on, off = {}, {}, {}
      for i = 0, 39 do
        if (mX[tmB + i] or 0) ~= b[i] then
          cl[#cl + 1] = i on[#on + 1] = mX[tmB + i] off[#off + 1] = b[i]
          local key, idx = P.keep(cX, mX[tmB + i] or 0, mX[atB + i] or 0)
          if key then m[key] = idx end
        end
      end
      icons[bitN] = { cells = cl, on = on, off = off, tiles = m }
    end
  end
  for i = 0, 359 do
    if a[i] ~= b[i] or a[i] ~= c[i] then mask[i] = b[i] dyn[#dyn + 1] = i end
  end
  -- (a masked cell shows what the run with no time printed left: B's)
  for i = 0, 359 do if mask[i] and i >= 40 then mask[i] = 0x7F end end
  local out = { page = snap(x, cA, mA, P, mask), dyn = dyn, icons = icons }
  for _, ic in pairs(icons) do
    for k, v in pairs(ic.tiles) do out.page.tiles[k] = v end
    ic.tiles = nil
  end
  for _, i in ipairs(dyn) do
    if i >= 40 then
      local r = math.floor(i / 20)
      out.rows = out.rows or {}
      out.rows[r] = out.rows[r] or i
    end
  end
  if x.ref155 then out.ref = snap(x, cA, mA, P) end
  out.pool = P.pool
  return out
end
M._gearClock155 = gearClock155

function M.register(T)
  T.readers.stats155 = stats155
  T.readers.dexEntry155 = dexEntry155
  T.readers.gearClock155 = gearClock155
end

return M
