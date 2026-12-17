-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 157: THE POKEGEAR'S MAP, PHONE AND RADIO CARDS RUN FRAME BY
-- FRAME FROM THE PLAYER'S ROM.
--
-- Round 156's frame runner (src/import/Gen2Screens156.lua) with the sprite
-- animation engine live: InitSpriteAnimStruct, ClearSpriteAnims(2) and
-- UpdateSprites run as the cartridge's own code (r153's machine gives them
-- as plain returns), so the card pointer, the player icon, the map cursor and
-- the radio's needle land in the shadow OAM the way the cartridge puts them.
-- Two more pieces of the vblank are given here: wTextDelayFrames counts down
-- once a frame (JoyTextDelay's held-button repeat reads it), and the overworld
-- object palettes are loaded first (LoadMapPals; the player icon uses them).
-- GetWorldMapLocation is given natively (it answers the landmark asked for),
-- and GetMapPhoneService (the map has service, unless a run asks otherwise).
--
-- gearCards157 (Gold / Silver / Crystal):
--   arrow[card]      the card pointer's OAM { y, x, tile, attr } per card
--   clockBgp / At    the clock card's BG palettes on screen (wBGPals2) and
--                    the attributes as shown (window over BG)
--                    (wPokegearCard 0 clock, 1 map, 2 phone, 3 radio)
--   map[region]      region "johto" / "kanto": frame (the card with the
--                    landmark name blanked), name = { first cell per row },
--                    limits = { lo, hi } the landmarks UP / DOWN cycle through
--                    (Kanto: limits / limitsHof, TownMap_GetKantoLandmarkLimits'
--                    two `ld d / ld e` pairs, the HALL OF FAME one first)
--   player / playerF the player icon's animation: steps { dur, oam (y, x
--                    relative to GetLandmarkCoords' y / x) }; F = the girl
--   cursor           the map cursor's OAM, relative to its landmark
--   kanto            PokegearMap_CheckRegion's `cp n / jr nc` (KANTO first)
--   phone            frame (the list blanked), slot0 = { cursor cell, name
--                    cell, class cell }, step (cells per slot), slots (rows
--                    shown), size (numbers in the list), cursorOn / Hollow,
--                    dash codes, noService = "cell=code,..." (a map without
--                    service), sub[n] = { box = "cell=tmat,...",
--                    cur = { cell, step, on, off } } for 2 / 3 rows
--   radio            frame (knob 0), needle (OAM at knob 0; x + knob),
--                    nameCell, names[state][knob] = the name row's codes
--                    (state johto / johtoExpn / kanto / kantoExpn: the
--                    landmark's region, the EXPN card), held = frames between
--                    knob steps while UP is held, step / max
-- Nothing here holds cartridge data.  The joypad bits are the Game Boy's.
local H = require("src.import.Gen2Parity133")._h
local S = require("src.import.Gen2Screens155")
local F6 = require("src.import.Gen2Screens156")
local sym = H.sym

local M = {}

local hex, codes = S._hex, F6._codes
local function ram(x, ...) local s = S._ramSym(x, ...) return s and s.address end

local RIGHT, LEFT, UP, DOWN, A, B = 0x10, 0x20, 0x40, 0x80, 0x01, 0x02

-- the routines the frame runner leaves native that the cards need run
local LIVE = { "InitSpriteAnimStruct", "ClearSpriteAnims2", "ClearSpriteAnims", "UpdateSprites" }

local function unhook(x, cpu, n)
  local w = sym(x, n)
  if not w then return end
  if w.address < 0x4000 then cpu.hooks[w.address] = nil else cpu.bankHooks[w.bank * 65536 + w.address] = nil end
end

-- one Pokegear run: mem (invented RAM), frames, input(f), onFrame(c, m, f),
-- landmark (GetWorldMapLocation's answer)
local function gearRun(x, mem, frames, input, onFrame, landmark, noService)
  local tod = ram(x, "wTimeOfDayPal")
  if tod then mem[tod] = 1 end -- DAY
  local tdf = ram(x, "wTextDelayFrames")
  local wl = sym(x, "GetWorldMapLocation")
  return F6._runFrames(x, "PokeGear", mem, frames, {
    input = input,
    setup = function(cpu)
      for _, n in ipairs(LIVE) do unhook(x, cpu, n) end
      local lp = sym(x, "LoadMapPals")
      if lp then S._call(cpu, lp, 2000000) end
      -- GetMapPhoneService: 0 = the map has service (the signal bars)
      local ps = sym(x, "GetMapPhoneService")
      if ps then
        local function svc(c) c.a = noService and 1 or 0 c.fz = c.a == 0 c.pc = c:pop() end
        if ps.address < 0x4000 then cpu.hooks[ps.address] = svc else cpu.bankHooks[ps.bank * 65536 + ps.address] = svc end
      end
      if landmark and wl then
        local function give(c) c.a = landmark c.pc = c:pop() end
        if wl.address < 0x4000 then cpu.hooks[wl.address] = give else cpu.bankHooks[wl.bank * 65536 + wl.address] = give end
      end
    end,
    onFrame = function(c, m, f)
      if tdf and (m[tdf] or 0) > 0 then m[tdf] = m[tdf] - 1 end
      if onFrame then onFrame(c, m, f) end
    end,
  })
end
M._gearRun = gearRun

-- the screen as the PPU shows it, cell by cell (20 x 18): the window where
-- WX / WY put it, else the BG map LCDC bit 3 picks, scrolled by SCX / SCY
-- (the Pokegear flips cards between the window and the BG, all on whole
-- cells).  -> { tm, at } hex, tiles, bgp, obp
local function frame(x, cpu, mem, P)
  local lcdc = cpu.ram[0xFF40] or 0
  if lcdc < 0x80 then lcdc = 0xE3 end
  local function h8(n) local v = ram(x, n) return v and (mem[v] or 0) or 0 end
  local scx, scy, wx, wy = h8("hSCX"), h8("hSCY"), h8("hWX"), h8("hWY")
  local winOn = math.floor(lcdc / 32) % 2 == 1 and wx <= 166 and wy <= 143
  local bgB = math.floor(lcdc / 8) % 2 == 1 and 0x9C00 or 0x9800
  local wB = math.floor(lcdc / 64) % 2 == 1 and 0x9C00 or 0x9800
  local tm, at, tiles = {}, {}, {}
  for r = 0, 17 do
    for c = 0, 19 do
      local px, py = c * 8, r * 8
      local a
      if winOn and py >= wy and px >= wx - 7 then
        a = wB + math.floor((py - wy) / 8) * 32 + math.floor((px - wx + 7) / 8)
      else
        a = bgB + (math.floor((py + scy) / 8) % 32) * 32 + math.floor((px + scx) / 8) % 32
      end
      tm[#tm + 1] = cpu.ram[a] or 0
      at[#at + 1] = cpu.vram1[a] or 0
      local k, v = P.keep(cpu, tm[#tm], at[#at])
      if k then tiles[k] = v end
    end
  end
  return { tm = hex(tm), at = hex(at), tiles = tiles, bgp = F6._pals(x, cpu, mem), obp = F6._pals(x, cpu, mem, true) }
end

local function oamOf(x, m)
  local s = S._ramSym(x, "wShadowOAM", "wVirtualOAM", "wOAMBuffer", "wSprites")
  local o = {}
  for e = 0, 39 do
    local a = s.address + e * 4
    o[e] = { m[a] or 0, m[a + 1] or 0, m[a + 2] or 0, m[a + 3] or 0 }
  end
  return o
end

local function keepObjs(P, tiles, c, list)
  for _, e in ipairs(list) do
    local k, v = P.keepObj(c, e[3], math.floor(e[4] / 8) % 2 == 1)
    if k then tiles[k] = v end
  end
end

local function landmarkCoords(x, L)
  local g = sym(x, "GetLandmarkCoords")
  if not g then return nil end
  local cpu = S._boot(x, {}, true)
  cpu.e = L
  if not S._call(cpu, g, 200000) then return nil end
  return cpu.d, cpu.e
end

local function kantoFirst(x)
  local cr = sym(x, "PokegearMap_CheckRegion")
  if not cr then return nil end
  local ops = H.decode(x, cr.bank, cr.address, 10, true)
  for i, o in ipairs(ops) do
    if o.op == 0xFE and ops[i + 1] and ops[i + 1].op == 0x30 then return o.b1 end
  end
  return nil
end

-- strip the frame of what the app gives (tiles kept in the shared pool)
local function keepFrame(F, tiles)
  for k, v in pairs(F.tiles or {}) do tiles[k] = v end
  F.tiles = nil
  F.oam = nil
  return F
end

local function setCells(h, set)
  local t = codes(h)
  local n = #h / 2
  for cell, v in pairs(set) do t[cell] = v end
  local o = {}
  for i = 0, n - 1 do o[i + 1] = t[i] end
  return hex(o)
end

-- ------------------------------------------------------------ map card
local SETTLE = 50 -- the map card is up (RIGHT on frame 40)

local function mapCard(x, P, tiles, out)
  local flags = ram(x, "wPokegearFlags")
  local curL = ram(x, "wPokegearMapCursorLandmark")
  local card = ram(x, "wPokegearCard")
  if not (flags and curL and card) then return "symbols" end
  local kf = kantoFirst(x)
  out.kanto = kf
  local function region(L, name, girl, cycle)
    local mem = {}
    mem[flags] = 0x07
    local g = ram(x, "wPlayerGender")
    if g and girl then mem[g] = 1 end
    local base, bm, arrowF, curSlots
    local seen = {}
    local steps, last = {}, nil
    local snaps = {}
    local presses = cycle and 14 or 1
    local frames = SETTLE + 46 + presses * 6
    gearRun(x, mem, frames, function(f)
      if f == 40 then return RIGHT end
      if f >= SETTLE + 46 and (f - SETTLE - 46) % 6 == 0 then return UP end
      return 0
    end, function(c, m, f)
      if f == SETTLE - 2 then arrowF = oamOf(x, m) end
      if f >= SETTLE and f < SETTLE + 45 then snaps[f] = oamOf(x, m) end
      if f == SETTLE + 45 then
        base = frame(x, c, m, P)
        bm = codes(base.tm)
        -- the font: every glyph a landmark name can print ($80-$FF)
        for t = 0x80, 0xFF do local k, v = P.keep(c, t, 0) if k then tiles[k] = v end end
      end
      if f > SETTLE + 46 and (f - SETTLE - 46) % 6 == 5 and base then
        local o = oamOf(x, m)
        if not curSlots then
          curSlots = {}
          local before = snaps[SETTLE + 44]
          for e = 0, 39 do
            if o[e][1] ~= before[e][1] or o[e][2] ~= before[e][2] then curSlots[e] = true end
          end
          local ly, lx = landmarkCoords(x, m[curL] or 0)
          local cur = {}
          for e = 0, 39 do if curSlots[e] then cur[#cur + 1] = { o[e][1] - ly, o[e][2] - lx, o[e][3], o[e][4] } end end
          keepObjs(P, tiles, c, cur)
          if not girl then out.cursor = cur end
        end
        if cycle then
          local lm = m[curL] or 0
          if not seen.done then
            seen.list = seen.list or { L }
            if lm == L then seen.done = true else seen.list[#seen.list + 1] = lm end
          end
          local now = codes(frame(x, c, m, P).tm)
          for i = 0, 359 do if now[i] ~= bm[i] then seen[i] = true end end
        end
      end
    end, L)
    if not base then return nil end
    -- the player icon: the slots below the card strip that the cursor's are not
    local ly, lx = landmarkCoords(x, L)
    local pl = {}
    for f = SETTLE, SETTLE + 44 do
      local o, list = snaps[f], {}
      for e = 0, 39 do
        if o[e][1] >= 0x30 and o[e][1] < 160 and not (curSlots and curSlots[e]) then
          list[#list + 1] = { o[e][1] - ly, o[e][2] - lx, o[e][3], o[e][4] }
        end
      end
      local key = require("src.link.Json").encode(list)
      if key ~= last then steps[#steps + 1] = { dur = 0, oam = list } last = key end
      steps[#steps].dur = steps[#steps].dur + 1
    end
    -- (the first and last steps are cut by the window: drop the partial ends)
    if #steps > 3 then table.remove(steps, #steps) end
    -- the arrow on the map card
    local arrow = {}
    for e = 0, 39 do local v = arrowF and arrowF[e] if v and v[1] > 0 and v[1] < 0x30 then arrow[#arrow + 1] = v end end
    return { base = base, steps = steps, arrow = arrow, seen = seen }
  end
  local J = region(1, "johto", false, true)
  if not J then return "map run" end
  -- player / cursor tiles: from a short run's VRAM
  local function objTiles(L, girl)
    local mem = {}
    mem[flags] = 0x07
    local g = ram(x, "wPlayerGender")
    if g and girl then mem[g] = 1 end
    gearRun(x, mem, SETTLE + 46, function(f) return f == 40 and RIGHT or 0 end, function(c, m, f)
      if f >= SETTLE and f <= SETTLE + 45 then
        local o = oamOf(x, m)
        local list = {}
        for e = 0, 39 do if o[e][1] > 0 and o[e][1] < 160 then list[#list + 1] = o[e] end end
        keepObjs(P, tiles, c, list)
      end
    end, L)
  end
  objTiles(1, false)
  local function regionOut(R)
    local bm = codes(R.base.tm)
    local cells, cnt = {}, {}
    for i = 0, 359 do if R.seen[i] then cells[#cells + 1] = i cnt[bm[i]] = (cnt[bm[i]] or 0) + 1 end end
    table.sort(cells)
    local blank, best = 0x7F, -1
    for k, v in pairs(cnt) do if v > best then blank, best = k, v end end
    local set = {}
    for _, i in ipairs(cells) do set[i] = blank end
    R.base.tm = setCells(R.base.tm, set)
    -- the first cell of each row the name prints to
    local rows = {}
    for _, i in ipairs(cells) do
      local r = math.floor(i / 20)
      if not rows[r] or i < rows[r] then rows[r] = i end
    end
    local starts = {}
    for _, i in pairs(rows) do starts[#starts + 1] = i end
    table.sort(starts)
    return { frame = keepFrame(R.base, tiles), name = starts, blank = blank }
  end
  out.map = { johto = regionOut(J) }
  -- the cursor's limits: `ld d, hi / ld e, lo` (PokegearMap_JohtoMap;
  -- TownMap_GetKantoLandmarkLimits: HALL OF FAME first, then .not_hof)
  local function pairsOf(s0, n)
    if not s0 then return {} end
    local o, d = {}, nil
    for _, op in ipairs(H.decode(x, s0.bank, s0.address, n, true)) do
      if op.op == 0x16 then d = op.b1 end
      if op.op == 0x1E and d then o[#o + 1] = { lo = op.b1, hi = d } d = nil end
    end
    return o
  end
  local jl = pairsOf(sym(x, "PokegearMap_JohtoMap"), 3)
  if jl[1] then out.map.johto.limits = jl[1] end
  out.player = J.steps
  out.arrow[1] = J.arrow
  if kf then
    local K = region(kf, "kanto", false, true)
    if K then
      out.map.kanto = regionOut(K)
      local kl = pairsOf(sym(x, "TownMap_GetKantoLandmarkLimits"), 8)
      if kl[2] then out.map.kanto.limitsHof, out.map.kanto.limits = kl[1], kl[2] end
    end
  end
  if ram(x, "wPlayerGender") and x.version == "crystal" then
    local Fm = region(1, "johto", true, false)
    if Fm then out.playerF = Fm.steps objTiles(1, true) end
  end
  return nil
end

-- ------------------------------------------------------------ phone card
local function phoneCard(x, P, tiles, out)
  local flags = ram(x, "wPokegearFlags")
  local list = ram(x, "wPhoneList")
  if not (flags and list) then return "symbols" end
  -- PH: the phone card (RIGHT twice) with `nums` in the list; presses after
  local T0 = 90
  local function run(nums, presses, snapAt)
    local mem = {}
    mem[flags] = 0x07
    for i, v in ipairs(nums) do mem[list + i - 1] = v end
    local got = {}
    gearRun(x, mem, snapAt[#snapAt] + 1, function(f)
      if f == 40 or f == 50 then return RIGHT end
      return presses[f] or 0
    end, function(c, m, f)
      for _, s in ipairs(snapAt) do
        if f == s then
          got[s] = frame(x, c, m, P)
          got[s].arrow = oamOf(x, m)
        end
      end
    end)
    return got
  end
  -- 0: an empty list; 1: MOM (a permanent number) then a trainer number
  local e = run({}, { [T0] = DOWN }, { T0 - 2, T0 + 8 })
  local E0, E1 = e[T0 - 2], e[T0 + 8]
  if not (E0 and E1) then return "phone run" end
  local f1 = run({ 1, 5 }, { [T0] = A, [T0 + 12] = DOWN }, { T0 - 2, T0 + 10, T0 + 20 })
  local L0, Sub2, Sub2d = f1[T0 - 2], f1[T0 + 10], f1[T0 + 20]
  local f2 = run({ 1, 5 }, { [T0] = DOWN, [T0 + 8] = A, [T0 + 20] = DOWN }, { T0 + 18, T0 + 28 })
  local Sub3, Sub3d = f2[T0 + 18], f2[T0 + 28]
  if not (L0 and Sub2 and Sub3) then return "phone runs" end
  local e0, e1, l0 = codes(E0.tm), codes(E1.tm), codes(L0.tm)
  -- the cursor: where the empty list's two frames differ (row 0 -> row 1)
  local cur0, cur1
  for i = 0, 359 do
    if e0[i] ~= e1[i] then
      if not cur0 then cur0 = i elseif not cur1 then cur1 = i end
    end
  end
  if not (cur0 and cur1) then return "phone cursor" end
  local step = cur1 - cur0
  local on, off = e0[cur0], e1[cur0]
  -- the dashes: right of the cursor on its row
  local dash = {}
  for c = cur0 + 1, cur0 + 18 do
    if e0[c] == off then break end
    dash[#dash + 1] = e0[c]
  end
  -- slots shown: dash rows down the card
  local slots = 0
  while e0[cur0 + slots * step + 1] == dash[1] do slots = slots + 1 end
  -- the trainer's class row: slot 1's second row in L0
  local classCell
  for c = cur0 + step + 20, cur0 + step + 20 + 18 do
    if l0[c] ~= off and l0[c] ~= e0[c] then classCell = c - step break end
  end
  -- the chrome: dashes, the cursor and the printed names blanked
  local set = {}
  for k = 0, slots - 1 do
    set[cur0 + k * step] = off
    for c = 1, 18 do
      local i = cur0 + k * step + c
      if e0[i] == dash[1] or (dash[c] and e0[i] == dash[c]) then set[i] = off end
      if l0[i] ~= e0[i] then set[i] = off end
      local j = i + 20
      if l0[j] ~= e0[j] then set[j] = off end
    end
  end
  E0.tm = setCells(E0.tm, set)
  local ph = {
    cursorCell = cur0, nameCell = cur0 + 1, classCell = classCell, step = step, slots = slots,
    cursorOn = on, blank = off, dash = hex(dash),
  }
  -- the list's length: DOWN until the cursor stops (wPhoneList's slots)
  do
    local presses = {}
    for k = 0, 30 do presses[T0 + k * 6] = DOWN end
    local cp, sp = ram(x, "wPokegearPhoneCursorPosition"), ram(x, "wPokegearPhoneScrollPosition")
    local mem = {}
    mem[flags] = 0x07
    local maxPos = 0
    if cp and sp then
      gearRun(x, mem, T0 + 31 * 6, function(f) if f == 40 or f == 50 then return RIGHT end return presses[f] or 0 end,
        function(c, m, f) local v = (m[cp] or 0) + (m[sp] or 0) if v > maxPos then maxPos = v end end)
      ph.size = maxPos + 1
    end
  end
  -- a map without service: the cells that change (the signal bars)
  do
    local mem = {}
    mem[flags] = 0x07
    local nsF
    gearRun(x, mem, T0 - 1, function(f) if f == 40 or f == 50 then return RIGHT end return 0 end,
      function(c, m, f) if f == T0 - 2 then nsF = frame(x, c, m, P) end end, nil, true)
    if nsF then
      local a, b = e0, codes(nsF.tm)
      local o = {}
      for i = 0, 359 do if a[i] ~= b[i] then o[#o + 1] = string.format("%d=%02x", i, b[i]) end end
      ph.noService = table.concat(o, ",")
      for k, v in pairs(nsF.tiles) do tiles[k] = v end
    end
  end
  -- the hollow cursor (the submenu is up)
  ph.cursorHollow = codes(Sub2.tm)[cur0]
  -- the submenus: the box = the rectangle where they differ from the list
  local function sub(F, Fd)
    local a, b, at = codes(F.tm), l0, codes(F.at)
    local d = codes(Fd.tm)
    local r0, r1, c0, c1 = 99, -1, 99, -1
    for i = 0, 359 do
      if a[i] ~= b[i] and i ~= cur0 and i ~= cur0 + step then
        local r, c = math.floor(i / 20), i % 20
        if true then
          r0, r1, c0, c1 = math.min(r0, r), math.max(r1, r), math.min(c0, c), math.max(c1, c)
        end
      end
    end
    if r1 < 0 then return nil end
    local box = {}
    for r = r0, r1 do for c = c0, c1 do local i = r * 20 + c box[i] = { a[i], at[i] } end end
    -- the cursor: the two cells the DOWN moved it between
    local c1c, c2c
    for i = 0, 359 do
      if a[i] ~= d[i] and box[i] then if not c1c then c1c = i elseif not c2c then c2c = i end end
    end
    return { box = box, cur = { cell = c1c, step = c2c and (c2c - c1c), on = c1c and a[c1c], off = c2c and a[c2c] }, keep = F }
  end
  ph.sub = { [2] = sub(Sub2, Sub2d), [3] = sub(Sub3, Sub3d) }
  for _, s in pairs(ph.sub) do
    if s then
      for k, v in pairs(s.keep.tiles or {}) do tiles[k] = v end
      s.keep = nil
      local bx = {}
      for i, v in pairs(s.box) do bx[#bx + 1] = string.format("%d=%02x%02x", i, v[1], v[2]) end
      table.sort(bx)
      s.box = table.concat(bx, ",")
    end
  end
  for k, v in pairs(L0.tiles or {}) do tiles[k] = v end
  for k, v in pairs(Sub3.tiles or {}) do tiles[k] = v end
  -- the card pointer on the phone card
  local arrow = {}
  for e = 0, 39 do local v = E0.arrow[e] if v[1] > 0 and v[1] < 0x30 then arrow[#arrow + 1] = v end end
  out.arrow[2] = arrow
  E0.arrow = nil
  ph.frame = keepFrame(E0, tiles)
  out.phone = ph
  return nil
end

-- ------------------------------------------------------------ radio card
local function radioCard(x, P, tiles, out)
  local flags = ram(x, "wPokegearFlags")
  local knob = ram(x, "wRadioTuningKnob")
  if not (flags and knob) then return "symbols" end
  local T0 = 120
  local base, bt, baseO
  local nameCells = nil
  local changes = {}
  local needleSlots
  local lastK = 0
  local held = 260
  -- one sweep: UP held from knob 0 to the top; the station name per knob
  -- (`first`: UP held, for the repeat's timing and the needle; else UP
  -- tapped every TAP frames, the name read on the frame before the next tap,
  -- once the card has settled on the knob)
  local TAP = 10
  local function sweep(landmark, fl, first)
    local mem = {}
    mem[flags] = fl
    local names = {}
    local kk0, bt0 = 0, nil
    gearRun(x, mem, T0 + (first and held or TAP * 42), function(f)
      if f == 40 or f == 50 or f == 90 then return RIGHT end
      if f >= T0 and (first or (f - T0) % TAP == 0) then return UP end
      return 0
    end, function(c, m, f)
      if f == T0 - 2 then
        local F = frame(x, c, m, P)
        bt0 = codes(F.tm)
        if first then base, bt, baseO = F, bt0, oamOf(x, m) end
      end
      if f >= T0 and bt0 then
        local k = m[knob] or 0
        if k ~= kk0 then
          if first then
            changes[#changes + 1] = f - T0
            if not needleSlots then
              local o = oamOf(x, m)
              needleSlots = {}
              for e = 0, 39 do if o[e][2] ~= baseO[e][2] and o[e][1] > 0 then needleSlots[e] = { baseO[e][1], o[e][2] - k, o[e][3], o[e][4] } end end
            end
            lastK = k
          end
          kk0 = k
        end
        local want = (first and not nameCells) or (not first and (f - T0) % TAP == TAP - 1)
        local F = want and frame(x, c, m, P)
        local now = F and codes(F.tm)
        if F and not nameCells then
          for i = 0, 359 do
            if now[i] ~= bt0[i] then
              local r0 = math.floor(i / 20)
              nameCells = {}
              for j = r0 * 20, r0 * 20 + 19 do if now[j] ~= bt0[j] then nameCells[#nameCells + 1] = j end end
              break
            end
          end
        end
        if F and nameCells and not first then
          -- (the row from the first changed cell to the box's edge)
          local o, any = {}, false
          for i = nameCells[1], nameCells[1] + 17 do
            o[#o + 1] = now[i]
            if now[i] ~= bt0[i] then any = true end
          end
          if any then
            names[k] = hex(o)
            for kk, v in pairs(F.tiles) do tiles[kk] = v end
          end
        end
      end
    end, landmark)
    return names
  end
  local kf = out.kanto or 0x2F
  sweep(1, 0x07, true)
  local states = {
    johto = sweep(1, 0x07),
    johtoExpn = sweep(1, 0x0F),
    kanto = sweep(kf, 0x07),
    kantoExpn = sweep(kf, 0x0F),
  }
  if not base then return "radio run" end
  local arrow = {}
  for e = 0, 39 do
    local v = baseO[e]
    if v[1] > 0 and v[1] < 0x30 and not (needleSlots and needleSlots[e]) then arrow[#arrow + 1] = v end
  end
  out.arrow[3] = arrow
  local needle = {}
  for e = 0, 39 do if needleSlots and needleSlots[e] then needle[#needle + 1] = needleSlots[e] end end
  -- the knob's steps: the first held step, then the repeat
  local held2 = {}
  for i = 1, #changes do held2[i] = changes[i] - (changes[i - 1] or 0) end
  local maxK = lastK
  out.radio = {
    frame = keepFrame(base, tiles), needle = needle, nameCell = nameCells and nameCells[1],
    names = states, held = held2, max = maxK, step = 2,
  }
  return nil
end

-- clock card's pointer (wPokegearCard 0) and the OBJ tiles of every pointer
local function arrows(x, P, tiles, out)
  local flags = ram(x, "wPokegearFlags")
  local mem = {}
  mem[flags] = 0x07
  gearRun(x, mem, 140, function(f)
    if f == 40 or f == 70 or f == 100 then return RIGHT end
    return 0
  end, function(c, m, f)
    local o = oamOf(x, m)
    local list = {}
    for e = 0, 39 do if o[e][1] > 0 and o[e][1] < 160 then list[#list + 1] = o[e] end end
    keepObjs(P, tiles, c, list)
    if f == 38 then
      -- the clock card's BG palettes as the vblank pushes them (wBGPals2)
      out.clockBgp = F6._pals(x, c, m)
      -- and its attributes as shown (the text box is in the window there)
      out.clockAt = frame(x, c, m, P).at
      local a = {}
      for e = 0, 39 do if o[e][1] > 0 and o[e][1] < 0x30 then a[#a + 1] = o[e] end end
      out.arrow[0] = a
    end
  end, 1)
end

local function gearCards157(x)
  if x.version == "prism" or x.version == "polishedcrystal" then return nil end
  if not (sym(x, "PokeGear") and ram(x, "wPokegearFlags")) then return { error = "symbols" } end
  local P = F6._newPool()
  local tiles = {}
  local out = { arrow = {} }
  local why = mapCard(x, P, tiles, out)
  if why then return { error = "map " .. why } end
  why = phoneCard(x, P, tiles, out)
  if why then return { error = "phone " .. why } end
  why = radioCard(x, P, tiles, out)
  if why then return { error = "radio " .. why } end
  arrows(x, P, tiles, out)
  out.tiles, out.pool, out.lcdc = tiles, P.pool, F6._lcdc(x)
  return out
end
M._gearCards157 = gearCards157


-- ------------------------------------------------------------ evoAnim157
-- evoAnim157 (Gold / Silver / Crystal / Polished): EvolutionAnimation's own
--   timeline.  Run frame by frame on two invented species, with the field's
--   hWY / hWX (the window off the screen: r156's run left hWY 0 from an
--   all-zero RAM, so the empty window covered the screen -- the "all white"
--   evolution).  Per frame: which pic the BG shows (the tiles at the pic's
--   cells hashed against the old pic's first frame), BG palette 0, and the
--   sprites (the balls of light).  The pic the last frame shows is the new
--   form's; any other is the old one's.
--     segs     { dur, pic "old" / "new", rows (per pic row "o" / "n": the
--              map changing over a third at a time), pal "old" / "new" /
--              4 colours hex }
--     picCell  the pic's top-left cell; mirror = wBoxAlignment set (x flip)
--     balls    from frame `ballsAt`: per frame the OAM hex (y x tile attr)
--     frames   the run's length; obp the OBJ palettes; tiles / pool (OBJ)
local function evoAnim157(x)
  if x.version == "prism" then return nil end
  local oldA, newA = ram(x, "wEvolutionOldSpecies"), ram(x, "wEvolutionNewSpecies")
  local wy, wx = ram(x, "hWY"), ram(x, "hWX")
  local tmB = S._bases(x)
  local oamS = S._ramSym(x, "wShadowOAM", "wVirtualOAM", "wOAMBuffer", "wSprites")
  if not (sym(x, "EvolutionAnimation") and oldA and newA and wy and tmB and oamS) then return { error = "symbols" } end
  local P = F6._newPool()
  local tiles = {}
  local mem = {}
  mem[oldA], mem[newA] = 155, 156
  mem[wy], mem[wx or wy] = 0x90, 7
  local segs, last = {}, nil
  local oldPal, picCell
  local balls, ballsAt, obp = {}, nil, nil
  local n = 0
  local function picHash(c, m, only)
    if not picCell then return nil end
    local o = {}
    for r = only or 0, only or 6 do
      for cc = 0, 6 do
        local t = c.ram[0x9800 + (math.floor(picCell / 20) + r) * 32 + picCell % 20 + cc] or 0
        local base = t < 0x80 and (0x9000 + t * 16) or (0x8800 + (t - 0x80) * 16)
        for i = 0, 15 do o[#o + 1] = c.ram[base + i] or 0 end
      end
    end
    return hex(o)
  end
  local _, _, frames = F6._runFrames(x, "EvolutionAnimation", mem, 900, {
    setup = function(cpu) for _, nm in ipairs(LIVE) do unhook(x, cpu, nm) end end,
    onFrame = function(c, m, f)
      n = f
      local pal = F6._pals(x, c, m)
      local p0 = {}
      for i = 1, 4 do p0[i] = string.format("%02x%02x%02x", pal[i][1], pal[i][2], pal[i][3]) end
      local pk = table.concat(p0)
      if pk == "000000000000000000000000" then return end
      if not picCell then
        -- the pic: the first non-blank cell of the tile map
        for i = 0, 359 do if (m[tmB + i] or 0) ~= 0 and (m[tmB + i] or 0) ~= 0x7F then picCell = i break end end
        if not picCell then return end
        oldPal = pk
      end
      local pic = picHash(c, m)
      local rowsH = {}
      for r = 0, 6 do rowsH[r + 1] = picHash(c, m, r) end
      local nob = {}
      for e = 0, 39 do
        local a = oamS.address + e * 4
        local y = m[a] or 0
        if y > 0 and y < 160 then
          nob[#nob + 1] = string.format("%02x%02x%02x%02x", y, m[a + 1] or 0, m[a + 2] or 0, m[a + 3] or 0)
          local k, v = P.keepObj(c, m[a + 2] or 0, math.floor((m[a + 3] or 0) / 8) % 2 == 1)
          if k then tiles[k] = v end
        end
      end
      if #nob > 0 and not ballsAt then ballsAt = f obp = F6._pals(x, c, m, true) end
      if ballsAt then balls[#balls + 1] = table.concat(nob) end
      local key = table.concat(rowsH) .. pk
      if key ~= last then segs[#segs + 1] = { dur = 0, pic = pic, pal = pk, at = f, rowsH = rowsH } last = key end
      segs[#segs].dur = segs[#segs].dur + 1
    end })
  if not (picCell and #segs > 0) then return { error = "run" } end
  -- the last segment shows the new form, in its colours
  local newPal, newHash = segs[#segs].pal, segs[#segs].pic
  local newRows, oldRows = segs[#segs].rowsH, segs[1].rowsH
  for _, sg in ipairs(segs) do
    sg.pic = sg.pic == newHash and "new" or "old"
    local o = {}
    -- (a row both forms have alike is either: "b")
    for r = 1, 7 do
      local isN, isO = sg.rowsH[r] == newRows[r], sg.rowsH[r] == oldRows[r]
      o[r] = (isN and isO) and "b" or isN and "n" or "o"
    end
    sg.rows, sg.rowsH = table.concat(o), nil
    if sg.pal == oldPal then sg.pal = "old" elseif sg.pal == newPal then sg.pal = "new" end
  end
  return {
    segs = segs, picCell = picCell, mirror = true, balls = balls, ballsAt = ballsAt and (ballsAt - segs[1].at) or nil,
    frames = (frames or n) - segs[1].at + 1, obp = obp, tiles = tiles, pool = P.pool,
  }
end
M._evoAnim157 = evoAnim157

function M.register(T)
  T.readers.gearCards157 = gearCards157
  T.readers.evoAnim157 = evoAnim157
end

return M
