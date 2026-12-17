-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 156: WHOLE SCREENS RUN FRAME BY FRAME FROM THE PLAYER'S ROM.
--
-- Round 155 ran single drawing routines.  The Pokedex's main screen needs
-- more than its tile map: the listing lives in the window (vBGMap1, shown
-- from hWX), the sidebar in the BG map (scrolled by hSCX), the cursor and
-- the scroll bar are sprites.  So this module runs the cartridge's screen
-- routine itself in src/core/Sm83Lite133.lua (the machine of r153 / r155)
-- one frame at a time: DelayFrame is given natively as one vblank, which
-- runs the cartridge's own UpdateBGMap (its copy of wTilemap / wAttrmap to
-- the BG maps by hBGMapMode) and sets hJoypadDown from an invented input
-- script, and the run stops after the frames asked for.  What the PPU would
-- show is then read off VRAM: both BG maps, the tiles, the palettes, the
-- shadow OAM, hSCX / hSCY / hWX / hWY.
--
--   frame shape   bg / win   { tm, at } hex (bg 32 x 18 cells, win 20 x 18)
--                 tiles      key (tile id, +256 = VRAM bank 1, +512 = an
--                            OBJ tile at $8000) -> pool index
--                 bgp / obp  8 palettes each (r, g, b 0-255)
--                 oam        40 x 4 bytes hex; scx scy wx wy
--
-- dexList156 (Gold / Silver / Crystal / Prism): the Pokedex main screen.
--   `Pokedex` run on invented seen / caught flags until the screen settles;
--   the listing rows (ball, name / dashes, old-mode number) and the SEEN /
--   OWN numbers are read off runs that differ, and blanked in the chrome.
--     chrome      the frame with those cells blanked
--     rows        { cell (window cell of row 0's ball), step, name, num }
--     ball        the caught ball tile code; dash = the unseen row's codes
--     seen / own  BG cells of the last digit PrintNum leaves
--     cursor      per listing row 0-6: the OAM the cursor routine leaves
--                 (new / ABC mode, and old mode)
--     bar         { x, top, span, tile, attr } the scroll bar sprite: the y
--                 Pokedex_PutScrollbarOAM gives for listing positions (runs)
-- Nothing here holds cartridge data.  The joypad bits are the Game Boy's
-- (A 1, B 2, SELECT 4, START 8, RIGHT 16, LEFT 32, UP 64, DOWN 128).
local H = require("src.import.Gen2Parity133")._h
local S = require("src.import.Gen2Screens155")
local sym = H.sym

local M = {}

local hex = S._hex
local function ram(x, ...) local s = S._ramSym(x, ...) return s and s.address end

-- a routine run inside a hook (the vblank), registers kept
local function nest(cpu, bank, addr, cap)
  local save = { cpu.a, cpu.b, cpu.c, cpu.d, cpu.e, cpu.h, cpu.l, cpu.fz, cpu.fn, cpu.fh, cpu.fc, cpu.pc, cpu.bank }
  local stop = 0xFFFD
  cpu:push(stop)
  local depth = cpu.sp
  cpu.bank = bank == 0 and 1 or bank
  cpu.pc = addr
  for _ = 1, cap or 200000 do
    if cpu.pc == stop and cpu.sp > depth then break end
    cpu:step()
  end
  cpu.a, cpu.b, cpu.c, cpu.d, cpu.e, cpu.h, cpu.l = save[1], save[2], save[3], save[4], save[5], save[6], save[7]
  cpu.fz, cpu.fn, cpu.fh, cpu.fc, cpu.pc, cpu.bank = save[8], save[9], save[10], save[11], save[12], save[13]
end
M._nest = nest

local STOP = "stop156"

-- run `entry` (a symbol) for `frames` frames.  opts.input(f) -> joypad bits
-- held on frame f; opts.onFrame(cpu, mem, f) after each vblank; opts.setup
-- (cpu, mem) before the run.  -> cpu, mem, frames run
local function runFrames(x, entry, mem, frames, opts)
  opts = opts or {}
  local s = type(entry) == "table" and entry or sym(x, entry)
  if not s then return nil, "no " .. tostring(entry) end
  local cpu = S._boot(x, mem, opts.noFont)
  local ub = sym(x, "UpdateBGMap")
  local df = sym(x, "DelayFrame")
  local pad = ram(x, "hJoypadDown")
  if not (ub and df and pad) then return nil, "symbols" end
  -- the waits and the tile / attribute map copies run as the cartridge's
  -- own code here (r153's machine gives them natively as returns)
  for _, n in ipairs({ "DelayFrames", "WaitBGMap", "WaitBGMap2", "ApplyTilemap", "ApplyTilemapInVBlank",
      "ApplyAttrmap", "ApplyAttrMap", "_CGB_FinishLayout", "ApplyAttrMapAndPals", "ApplyPals",
      "ClearSprites", "HideSprites" }) do
    local w = sym(x, n)
    if w and w.address < 0x4000 then cpu.hooks[w.address] = nil
    elseif w then cpu.bankHooks[w.bank * 65536 + w.address] = nil end
  end
  -- the overworld's vblank map (vBGMap0): screens that use the window put
  -- their second layer through hBGMapMode 3 / 4 (vBGMap1)
  local hb = ram(x, "hBGMapAddress")
  if hb then mem[hb] = 0x00 mem[hb + 1] = opts.bgMap or tonumber((x.opts156 or {}).bgmap) or 0x98 end
  local f = 0
  -- (the vblank's own frame counter, which blinking routines read)
  local vbc = ram(x, "hVBlankCounter")
  cpu.hooks[df.address] = function(c)
    f = f + 1
    if vbc then mem[vbc] = ((mem[vbc] or 0) + 1) % 256 end
    mem[pad] = opts.input and opts.input(f) or 0
    nest(c, ub.bank, ub.address, 100000)
    if opts.onFrame then opts.onFrame(c, mem, f) end
    if f >= frames then error(STOP, 0) end
    c.pc = c:pop()
  end
  if opts.setup then opts.setup(cpu, mem) end
  local ok, why = S._call(cpu, s, frames * 400000 + 4000000)
  if not ok and why ~= STOP then return nil, why, f end
  return cpu, mem, f
end
M._runFrames = runFrames

-- the palettes on screen: wBGPals2 / wOBPals2 (what the vblank pushes;
-- Prism's wBGPals / wOBPals), WRAM bank 5 above $D000
local function pals(x, cpu, mem, obj)
  local a = ram(x, obj and "wOBPals2" or "wBGPals2") or ram(x, obj and "wOBPals" or "wBGPals")
  if not a then return S._palettes(x, cpu, mem, obj) end
  local src = (a >= 0xD000 and a < 0xE000) and cpu.wramBank(5) or mem
  local out = {}
  for i = 0, 31 do
    local v = (src[a + i * 2] or 0) + (src[a + i * 2 + 1] or 0) * 256
    out[#out + 1] = { math.floor((v % 32) * 255 / 31), math.floor((math.floor(v / 32) % 32) * 255 / 31),
      math.floor((math.floor(v / 1024) % 32) * 255 / 31) }
  end
  return out
end
M._pals = pals

-- the PPU's view (vBGMap0 / vBGMap1 from VRAM, both banks)
local function frame(x, cpu, mem, P, extra)
  local function map(base, cols)
    local tm, at = {}, {}
    for r = 0, 17 do
      for c = 0, cols - 1 do
        local a = base + r * 32 + c
        tm[#tm + 1] = cpu.ram[a] or 0
        at[#at + 1] = cpu.vram1[a] or 0
      end
    end
    return tm, at
  end
  local btm, bat = map(0x9800, 32)
  local wtm, wat = map(0x9C00, 20)
  local tiles = {}
  for i = 1, #btm do local k, v = P.keep(cpu, btm[i], bat[i]) if k then tiles[k] = v end end
  for i = 1, #wtm do local k, v = P.keep(cpu, wtm[i], wat[i]) if k then tiles[k] = v end end
  local oamS = S._ramSym(x, "wShadowOAM", "wVirtualOAM", "wOAMBuffer", "wSprites")
  local oam = {}
  for i = 0, 159 do oam[i + 1] = oamS and mem[oamS.address + i] or 0 end
  -- OBJ tiles ($8000 + id * 16)
  for i = 0, 39 do
    local y, id, a = oam[i * 4 + 1], oam[i * 4 + 3], oam[i * 4 + 4]
    if y > 0 and y < 160 then
      local k, v = P.keepObj(cpu, id, math.floor(a / 8) % 2 == 1)
      if k then tiles[k] = v end
    end
  end
  for _, t in ipairs(extra or {}) do
    local k, v = P.keep(cpu, t % 256, t >= 256 and 8 or 0)
    if k then tiles[k] = v end
  end
  local function h8(n) local v = ram(x, n) return v and (mem[v] or 0) or 0 end
  return {
    bg = { tm = hex(btm), at = hex(bat) }, win = { tm = hex(wtm), at = hex(wat) },
    tiles = tiles, bgp = pals(x, cpu, mem), obp = pals(x, cpu, mem, true),
    oam = hex(oam), scx = h8("hSCX"), scy = h8("hSCY"), wx = h8("hWX"), wy = h8("hWY"),
  }
end
M._frame = frame

local function newPool()
  local P = S._newPool()
  function P.keepObj(cpu, id, bank1)
    local base = 0x8000 + id * 16
    local bb, any = {}, false
    for i = 0, 15 do
      local v = (bank1 and cpu.vram1[base + i] or cpu.ram[base + i]) or 0
      bb[i + 1] = v
      if v ~= 0 then any = true end
    end
    if not any then return nil end
    local h = hex(bb)
    if not P.idx[h] then P.pool[#P.pool + 1] = h P.idx[h] = #P.pool end
    return 512 + (bank1 and 256 or 0) + id, P.idx[h]
  end
  return P
end
M._newPool = newPool

local function setBit(mem, base, n)
  local i = n - 1
  local a = base + math.floor(i / 8)
  local v = mem[a] or 0
  if math.floor(v / 2 ^ (i % 8)) % 2 == 0 then mem[a] = v + 2 ^ (i % 8) end
end
M._setBit = setBit

local function codes(h)
  local o = {}
  for i = 1, #h / 2 do o[i - 1] = tonumber(h:sub(i * 2 - 1, i * 2), 16) end
  return o
end
M._codes = codes

-- ------------------------------------------------------------ dexList156
-- the frames `Pokedex` needs to settle on its main screen (InitPokedex,
-- the main screen's own waits); every run below goes this far first
local SETTLE = 30

-- wDexListingCursor / wDexListingScrollOffset / wPokedexOrder off
-- Pokedex_GetSelectedMon (`ld a, [cur] / ld hl, scroll / ... / ld hl, order`),
-- wDexListingEnd off Pokedex_PutScrollbarOAM's first load
local function dexRam(x)
  local g = sym(x, "Pokedex_GetSelectedMon")
  if not g then return nil end
  local cur, scroll, order, endA
  for _, o in ipairs(H.decode(x, g.bank, g.address, 16, true)) do
    if o.op == 0xFA and not cur then cur = o.w
    elseif o.op == 0x21 and not scroll then scroll = o.w
    elseif o.op == 0x21 and scroll and not order then order = o.w end
    if o.op == 0xC9 then break end
  end
  local sb = sym(x, "Pokedex_PutScrollbarOAM")
  if sb then
    for _, o in ipairs(H.decode(x, sb.bank, sb.address, 4, true)) do if o.op == 0xFA then endA = o.w break end end
  end
  return { cur = cur, scroll = scroll, order = order, listEnd = endA }
end
M._dexRam = dexRam

local function dexRun(x, seenL, caughtL, mode, input, frames, onFrame)
  local seen, caught = ram(x, "wPokedexSeen"), ram(x, "wPokedexCaught")
  if not (seen and caught) then return nil, "symbols" end
  local mem = {}
  for _, sp in ipairs(seenL) do setBit(mem, seen, sp) end
  for _, sp in ipairs(caughtL) do setBit(mem, caught, sp) end
  -- InitPokedex copies the saved mode (wLastDexMode) into wCurDexMode
  for _, n in ipairs({ "wCurDexMode", "wLastDexMode" }) do
    local a = ram(x, n)
    if a then mem[a] = mode or 0 end
  end
  return runFrames(x, "Pokedex", mem, frames or SETTLE, { input = input, onFrame = onFrame })
end
M._dexRun = dexRun

-- Pokedex_PutScrollbarOAM's numbers: y = top + floor(pos * span / end),
-- pos = end - 1 -> top + span (`ld bc, span` / `ld b, span` / `ld a, top`,
-- `ld a, x`, `ld a, tile`, `ld [hl], attr`)
local function scrollbar(x)
  local sb = sym(x, "Pokedex_PutScrollbarOAM")
  if not sb then return nil end
  local span, lds, attr = nil, {}, nil
  for _, o in ipairs(H.decode(x, sb.bank, sb.address, 40, true)) do
    if o.op == 0x01 and not span then span = o.w end
    if o.op == 0x3E then lds[#lds + 1] = o.b1 end
    if o.op == 0x36 then attr = o.b1 end
    if o.op == 0xC9 then break end
  end
  if not (span and #lds >= 3) then return nil end
  return { span = span, top = lds[#lds - 2], x = lds[#lds - 1], tile = lds[#lds], attr = attr or 0 }
end
M._scrollbar = scrollbar

-- the LCDC Init leaves (`ld a, n / ldh [rLCDC], a` with the display on)
function M._lcdc(x)
  local init = sym(x, "Init")
  local v
  if init then
    local ops = H.decode(x, 0, init.address, 200, true)
    for i, o in ipairs(ops) do
      if o.op == 0x3E and o.b1 >= 0x80 and ops[i + 1] and ops[i + 1].op == 0xE0 and ops[i + 1].b1 == 0x40 then v = o.b1 end
    end
  end
  return v
end

local function dexList156(x)
  if x.version == "polishedcrystal" then return nil end
  local R = dexRam(x)
  if not (sym(x, "Pokedex") and ram(x, "wPokedexSeen") and R and R.order and R.cur) then return { error = "symbols" } end
  local P = newPool()
  local tiles = {}
  local out = { modes = {} }
  local tmB = S._bases(x)
  local pf = sym(x, "Pokedex_PlaceFrontpicTopLeftCorner")
  if pf then for _, op in ipairs(H.decode(x, pf.bank, pf.address, 2, true)) do if op.op == 0x21 then out.pic = op.w - tmB end end end
  local function masked(F, dyn, n, bl)
    local tm = codes(F.tm)
    local t = {}
    for i = 0, n - 1 do t[i + 1] = dyn[i] and bl or tm[i] end
    return hex(t)
  end
  -- one dex mode (0 NEW, 1 OLD, 2 A to Z): its order, then
  -- A: entries 0, 3, 6 seen, 0 caught; B: 0, 1, 3, 6 seen, 1 and 6 caught
  local function layout(mode, fixed)
    local o = {}
    do
      local cpu, mem = dexRun(x, { 1 }, {}, mode == 2 and 0 or mode)
      if not cpu then return nil, "order " .. tostring(mem) end
      for k = 0, 47 do o[k] = mem[R.order + k] or 0 end
    end
    local cA, mA = dexRun(x, { o[0], o[3], o[6] }, { o[0] }, mode)
    if not cA then return nil, "A " .. tostring(mA) end
    local cB, mB = dexRun(x, { o[0], o[1], o[3], o[6] }, { o[1], o[6] }, mode)
    if not cB then return nil, "B " .. tostring(mB) end
    local fA, fB = frame(x, cA, mA, P), frame(x, cB, mB, P)
    local wa, wb = codes(fA.win.tm), codes(fB.win.tm)
    local ba, bb = codes(fA.bg.tm), codes(fB.bg.tm)
    local L = { scx = fA.scx, scy = fA.scy, wx = fA.wx, wy = fA.wy, order = o, cA = cA, mA = mA, fA = fA }
    -- the ball: A's entry 0 is caught, B's is not; B's entry 1 is
    local diffs = {}
    for i = 0, 359 do if wa[i] ~= wb[i] then diffs[#diffs + 1] = i end end
    local ball0, step, name0, num, blank
    if fixed then
      -- (A to Z: the listing moves with every name seen; NEW's rows)
      ball0, step, name0, num = fixed.rows.ball, fixed.rows.step, fixed.rows.name, fixed.rows.num
      L.ball, L.dash, blank = fixed.ball, fixed.dash, fixed.blank
    else
      for _, i in ipairs(diffs) do if wa[i] < 0x80 and wa[i] ~= wa[359] then ball0 = i break end end
      if not ball0 then return L end
      L.ball = wa[ball0]
      local ball1
      for _, i in ipairs(diffs) do if i > ball0 and wb[i] == L.ball then ball1 = i break end end
      step = ball1 and ball1 - ball0 or 40
      name0 = ball0 + 1
      -- the empty listing cell: past the dashes of A's entry 1
      blank = wa[name0 + step + 9]
      local dash = {}
      for k = 0, 9 do
        local v = wa[name0 + step + k]
        if v == blank then break end
        dash[#dash + 1] = v
      end
      L.dash = hex(dash)
      for i = ball0 - 20, ball0 + 12 do if i >= 0 and wa[i] and wa[i] >= 0xF6 then num = i break end end
    end
    L.blank = blank
    L.rows = { ball = ball0, name = name0, step = step, num = num }
    -- every listing cell blanked: seven entries, the ball's / name's row
    -- and the number's, up to the window's right frame
    local cols = math.floor((167 - (fA.wx or 7)) / 8)
    local edge = wa[ball0 - ball0 % 20 + cols - 1]
    local dynW = {}
    for k = 0, 6 do
      for _, r0 in ipairs({ ball0 - ball0 % 20, num and num - num % 20 or nil }) do
        for c = 0, cols - 1 do
          local i = r0 + k * step + c
          if i < 360 and wa[i] ~= edge then dynW[i] = true end
        end
      end
    end
    -- SEEN / OWN: the BG digit cells A and B differ in (3 -> 4 seen, 1 -> 2
    -- caught; PrintNum, three digits ending there)
    local nums = {}
    for i = 0, 32 * 18 - 1 do
      if ba[i] ~= bb[i] and ba[i] >= 0xF6 and bb[i] >= 0xF6 then nums[#nums + 1] = i end
    end
    L.seen, L.own = nums[1], nums[2]
    local dynB = {}
    for _, c in ipairs(nums) do for k = 0, 2 do dynB[c - k] = true end end
    if out.pic then
      local pr, pc = math.floor(out.pic / 20), out.pic % 20
      for r = 0, 6 do for c = 0, 6 do dynB[(pr + r) * 32 + pc + c] = true end end
      L.picAttr = codes(fA.bg.at)[pr * 32 + pc]
    end
    local blankB = L.seen and ba[L.seen - 2] or 0x7F
    L.chrome = {
      bg = { tm = masked(fA.bg, dynB, 32 * 18, blankB), at = fA.bg.at },
      win = { tm = masked(fA.win, dynW, 360, blank), at = fA.win.at },
      bgp = fA.bgp, obp = fA.obp,
    }
    for _, F in ipairs({ L.chrome.bg, L.chrome.win }) do
      local tm, at = codes(F.tm), codes(F.at)
      for i = 0, #tm do
        if tm[i] then local k, v = P.keep(cA, tm[i], at[i] or 0) if k then tiles[k] = v end end
      end
    end
    local k, v = P.keep(cA, L.ball, codes(fA.win.at)[ball0] or 0)
    if k then tiles[k] = v end
    -- the cursor per listing row: DOWN one frame in every eight from the
    -- top of a listing of 48 seen entries, the OAM read after each move
    local many = {}
    for n = 0, 47 do if o[n] and o[n] > 0 then many[#many + 1] = o[n] end end
    local press, snapAt = {}, {}
    for n = 1, 7 do press[SETTLE + n * 8] = true snapAt[SETTLE + n * 8 + 6] = n end
    local rows = {}
    local s = S._ramSym(x, "wShadowOAM", "wVirtualOAM", "wOAMBuffer", "wSprites")
    dexRun(x, many, { o[0] }, mode, function(f) return press[f] and 0x80 or 0 end, SETTLE + 7 * 8 + 8,
      function(c, m, f)
        if s and (f == SETTLE or snapAt[f]) then
          local row = f == SETTLE and 0 or snapAt[f]
          local keep = {}
          for e = 0, 39 do
            local y, xx, id, a = m[s.address + e * 4] or 0, m[s.address + e * 4 + 1] or 0, m[s.address + e * 4 + 2] or 0, m[s.address + e * 4 + 3] or 0
            if y > 0 and y < 160 then
              keep[#keep + 1] = string.format("%02x%02x%02x%02x", y, xx, id, a)
              local kk, vv = P.keepObj(c, id, math.floor(a / 8) % 2 == 1)
              if kk then tiles[kk] = vv end
            end
          end
          rows[row] = { oam = table.concat(keep), cur = m[R.cur] or 0, scroll = m[R.scroll] or 0 }
        end
      end)
    L.cursor = rows
    return L
  end
  -- the whole listing per mode, every species seen (Pokedex_OrderMonsByMode's
  -- wPokedexOrder up to wDexListingEnd): species indices in listing order
  out.orders = {}
  for _, mode in ipairs({ 0, 1 }) do
    local all = {}
    for sp = 1, 255 do all[#all + 1] = sp end
    local cpu, mem = dexRun(x, all, {}, mode)
    if cpu and R.listEnd then
      local n = mem[R.listEnd] or 0
      local o = {}
      for k = 0, n - 1 do o[#o + 1] = mem[R.order + k] or 0 end
      out.orders[mode] = hex(o)
    end
  end
  for _, mode in ipairs({ 0, 1, 2 }) do
    local L, why = layout(mode, mode == 2 and out.modes[0] or nil)
    if not L then return { error = why } end
    if not L.rows then return { error = "no ball (mode " .. mode .. ")" } end
    out.modes[mode] = L
  end
  local N = out.modes[0]
  -- the question mark an unseen entry shows: its 49 tiles and palettes
  if out.pic then
    local cQ, mQ = dexRun(x, { N.order[1] }, {}, 0)
    if cQ then
      local pr, pc = math.floor(out.pic / 20), out.pic % 20
      local q = {}
      for r = 0, 6 do
        for c = 0, 6 do
          local a = 0x9800 + (pr + r) * 32 + pc + c
          local id, aa = cQ.ram[a] or 0, cQ.vram1[a] or 0
          local base = id < 0x80 and (0x9000 + id * 16) or (0x8800 + (id - 0x80) * 16)
          local bb2 = {}
          for i = 0, 15 do bb2[i + 1] = (math.floor(aa / 8) % 2 == 1 and cQ.vram1[base + i] or cQ.ram[base + i]) or 0 end
          q[#q + 1] = hex(bb2)
        end
      end
      out.question = q
      out.questionPals = pals(x, cQ, mQ)
    end
  end
  -- the font: every glyph the rows and numbers print (codes $60-$FF)
  for t = 0x60, 0xFF do local k, v = P.keep(N.cA, t, 0) if k then tiles[k] = v end end
  out.bar = scrollbar(x)
  out.lcdc = M._lcdc(x)
  out.tiles = tiles
  out.pool = P.pool
  for mode, L in pairs(out.modes) do
    if x.ref156 then L.ref = L.fA end
    L.cA, L.mA, L.fA = nil, nil, nil
    if not x.ref156 then L.order = nil end
  end
  return out
end

M._dexList156 = dexList156

-- ------------------------------------------------------------ dexOption156
-- dexOption156 (Gold / Silver / Crystal / Prism): the option screen SELECT
--   opens.  `Pokedex` run with SELECT pressed, then DOWN one row at a time;
--   one whole frame per row (its description printed), the arrow forced lit.
--     sets.plain / sets.unown   { frames = { [row] = frame }, arrow = { [row]
--                 = BG cell (+1000: window cell) } }; unown = with the flag
--                 Pokedex_CheckUnlockedUnownMode tests set
--     arrowOn / arrowOff        Pokedex_BlinkArrowCursor's two `ld [hl], n`
local function dexOption156(x)
  if x.version == "polishedcrystal" then return nil end
  local up = sym(x, "Pokedex_UpdateOptionScreen")
  local bl = sym(x, "Pokedex_BlinkArrowCursor")
  local cu = sym(x, "Pokedex_CheckUnlockedUnownMode")
  local R = dexRam(x)
  if not (up and bl and cu and R and R.order) then return { error = "symbols" } end
  local tmB = S._bases(x)
  local out = { sets = {} }
  local lds = {}
  for _, o in ipairs(H.decode(x, bl.bank, bl.address, 16, true)) do if o.op == 0x36 then lds[#lds + 1] = o.b1 end end
  out.arrowOff, out.arrowOn = lds[1], lds[2]
  -- the two ArrowCursorData tables (`ld de, n`): without / with UNOWN
  local tabs = {}
  for _, o in ipairs(H.decode(x, up.bank, up.address, 8, true)) do if o.op == 0x11 then tabs[#tabs + 1] = o.w end end
  -- the flag: `ld a, [nn] / bit n, a`
  local flagA, flagBit
  for _, o in ipairs(H.decode(x, cu.bank, cu.address, 3, true)) do
    if o.op == 0xFA then flagA = o.w end
    if o.op == 0xCB and o.b1 and o.b1 >= 0x40 and o.b1 < 0x80 then flagBit = math.floor((o.b1 - 0x40) / 8) end
  end
  local P = newPool()
  local tiles = {}
  local seen, caught = ram(x, "wPokedexSeen"), ram(x, "wPokedexCaught")
  for _, which in ipairs({ "plain", "unown" }) do
    local tab = tabs[which == "plain" and 1 or 2]
    if which == "unown" and not (flagA and flagBit) then break end
    local n = tab and H.byte(x, up.bank, tab + 1) or 3
    local cellsA = {}
    for k = 0, n - 1 do
      local w = tab and H.word(x, up.bank, tab + 2 + k * 2)
      if w then cellsA[k] = w - tmB end
    end
    local press, snapAt = {}, {}
    press[SETTLE + 1] = 0x04
    for k = 1, n - 1 do press[SETTLE + 30 + (k - 1) * 20] = 0x80 end
    for k = 0, n - 1 do snapAt[SETTLE + 28 + k * 20] = k end
    local mem = {}
    setBit(mem, seen, 1)
    setBit(mem, caught, 1)
    if which == "unown" then mem[flagA] = 2 ^ flagBit end
    local frames, arrows = {}, {}
    local last = SETTLE + 28 + (n - 1) * 20 + 1
    runFrames(x, "Pokedex", mem, last, {
      input = function(f) return press[f] or 0 end,
      onFrame = function(c, m, f)
        local k = snapAt[f]
        if k then
          local F = frame(x, c, m, P)
          for kk, v in pairs(F.tiles) do tiles[kk] = v end
          F.tiles = nil
          for _, t in ipairs({ out.arrowOn, out.arrowOff }) do
            local kk, v = P.keep(c, t, 0)
            if kk then tiles[kk] = v end
          end
          -- the arrow lit in its cell (BG, or the window when it covers it)
          local cell = cellsA[k]
          if cell then
            local r, cc = math.floor(cell / 20), cell % 20
            local onWin = (F.wx or 167) <= 166 and cc * 8 >= (F.wx - 7) and r * 8 >= (F.wy or 0)
            if onWin then
              local wc = (r - math.floor((F.wy or 0) / 8)) * 20 + cc - math.floor((F.wx - 7) / 8)
              local t = codes(F.win.tm) t[wc] = out.arrowOn
              local h = {} for i = 0, 359 do h[i + 1] = t[i] end
              F.win.tm = hex(h)
              arrows[k] = 1000 + wc
            else
              local bc = r * 32 + cc + math.floor((F.scx or 0) / 8)
              local t = codes(F.bg.tm) t[bc] = out.arrowOn
              local h = {} for i = 0, 32 * 18 - 1 do h[i + 1] = t[i] end
              F.bg.tm = hex(h)
              arrows[k] = bc
            end
          end
          frames[k] = F
        end
      end })
    out.sets[which] = { frames = frames, arrow = arrows }
  end
  out.tiles, out.pool, out.lcdc = tiles, P.pool, M._lcdc(x)
  return out
end
M._dexOption156 = dexOption156

-- ------------------------------------------------------------ dexArea156
-- dexArea156 (Gold / Silver / Crystal / Prism): the entry page's AREA.
--   `Pokedex` run in A to Z mode on one seen + caught species, A (its
--   entry), RIGHT (AREA), A; the frame once the nests have blinked on.
--   Pokedex_GetArea draws JOHTO in vBGMap0 and KANTO in vBGMap1 (shown
--   by hWY 0, hidden by the hWY its LEFT writes).
--     frame       the screen with the header's name blanked; wy = JOHTO's
--     header      { cell, suffix } -- the name prints from `cell`, then the
--                 suffix (String_SNest) right after it
--     nests[sp]   [0] JOHTO / [1] KANTO: the nest icons' OAM y / x pairs
--                 Pokedex_GetArea.GetAndPlaceNest leaves (FindNest's
--                 landmarks through the cartridge's coordinates)
--     nest        { tile, attr } of an icon; blink = hVBlankCounter's bit
local function dexArea156(x)
  if x.version == "polishedcrystal" then return nil end
  local ga = sym(x, "Pokedex_GetArea")
  local gp = sym(x, "Pokedex_GetArea.GetAndPlaceNest")
  local oamS = S._ramSym(x, "wShadowOAM", "wVirtualOAM", "wOAMBuffer", "wSprites")
  if not (ga and gp and oamS and ram(x, "wPokedexSeen")) then return { error = "symbols" } end
  -- the species FindNest looks for: FindNest.SearchMapForMon's `ld a, [nn]`
  local spVar
  local sm = sym(x, "FindNest.SearchMapForMon")
  if sm then
    for _, o in ipairs(H.decode(x, sm.bank, sm.address, 6, true)) do if o.op == 0xFA then spVar = o.w break end end
  end
  if not spVar then return { error = "species var" } end
  local nSp = 0
  do
    local R = dexRam(x)
    local all = {}
    for sp = 1, 255 do all[#all + 1] = sp end
    local cpu, mem = dexRun(x, all, {}, 1)
    nSp = cpu and R and R.listEnd and mem[R.listEnd] or 251
  end
  local out = { nests = {} }
  local function nestsOf(sp, region)
    local mem = {}
    mem[spVar] = sp
    local cpu = S._boot(x, mem, true)
    cpu.a = region
    if not S._call(cpu, gp, 2000000) then return nil end
    local o = {}
    for e = 0, 39 do
      local y = mem[oamS.address + e * 4] or 0
      if y == 0 then break end
      o[#o + 1] = string.format("%02x%02x", y, mem[oamS.address + e * 4 + 1] or 0)
    end
    return table.concat(o)
  end
  local spA, spB
  for sp = 1, nSp do
    local j, k = nestsOf(sp, 0), nestsOf(sp, 1)
    if j or k then out.nests[sp] = { [0] = j or "", [1] = k or "" } end
    if j and #j >= 8 and not spA then spA = sp end
  end
  spA = spA or 1
  -- B: a species whose name has another length (the header's name cells)
  spB = spA == 1 and 4 or 1
  local P = newPool()
  local press = { [SETTLE + 1] = 0x01, [SETTLE + 40] = 0x10, [SETTLE + 50] = 0x01 }
  local function areaRun(sp, anyFrame)
    local got
    dexRun(x, { sp }, { sp }, 2, function(f) return press[f] or 0 end, SETTLE + 130,
      function(c, m, f)
        if f > SETTLE + 90 and not got and (anyFrame or (m[oamS.address] or 0) > 0) then got = frame(x, c, m, P) end
      end)
    return got
  end
  local FA, FB = areaRun(spA), areaRun(spB, true)
  if not (FA and FB) then return { error = "area run " .. tostring(spA) .. " " .. tostring(FA ~= nil) .. tostring(FB ~= nil) } end
  local a, b = codes(FA.bg.tm), codes(FB.bg.tm)
  -- the header: row 0; text from its first non-blank cell
  -- (the row's fill: its commonest code)
  local blank
  do
    local cnt, best = {}, 0
    for c = 0, 19 do cnt[a[c]] = (cnt[a[c]] or 0) + 1 if cnt[a[c]] > best then best, blank = cnt[a[c]], a[c] end end
  end
  local start
  for c = 0, 19 do if a[c] ~= blank or b[c] ~= blank then start = c break end end
  local function row(t) local o = {} for c = start or 0, 19 do if t[c] ~= blank then o[#o + 1] = t[c] else o[#o + 1] = -1 end end return o end
  local ra, rb = row(a), row(b)
  -- the common tail of the two rows' text is the suffix
  local function textOf(r) local o = {} for _, v in ipairs(r) do o[#o + 1] = v end while o[#o] == -1 do o[#o] = nil end return o end
  local ta, tb = textOf(ra), textOf(rb)
  local suf = {}
  while #ta > 0 and #tb > 0 and ta[#ta] == tb[#tb] do table.insert(suf, 1, ta[#ta]) ta[#ta] = nil tb[#tb] = nil end
  for i, v in ipairs(suf) do if v == -1 then suf[i] = blank end end
  out.header = { cell = start, suffix = hex(suf), blank = blank }
  local bt = codes(FA.bg.tm)
  for c = start or 0, 19 do bt[c] = blank end
  local h = {}
  for i = 0, 32 * 18 - 1 do h[i + 1] = bt[i] end
  FA.bg.tm = hex(h)
  out.frame = FA
  local o1 = FA.oam:sub(1, 8)
  out.nest = { tile = tonumber(o1:sub(5, 6), 16), attr = tonumber(o1:sub(7, 8), 16) }
  FA.oam = ""
  out.tiles = FA.tiles
  FA.tiles = nil
  out.pool = P.pool
  out.lcdc = M._lcdc(x)
  -- the KANTO view's hWY: Pokedex_GetArea.right's `xor a / ldh [hWY], a`
  out.wyKanto = 0
  if x.ref156 then out.spA, out.spB = spA, spB end
  return out
end
M._dexArea156 = dexArea156

-- ------------------------------------------------------------ statsPic156
-- statsPic156 (every Gen 2 cartridge with StatsScreen_PlaceFrontpic): the
--   species the STATS pic is NOT mirrored for.  Read off the routine's own
--   code: a `cp n / jr z, L` whose L starts `xor a / ld [nn], a` (it clears
--   wBoxAlignment, so _PrepMonFrontpic lays the pic out unflipped -- Gold /
--   Silver / Crystal's UNOWN; Prism has no such branch).
--     noMirror   { [species index] = true }
local function statsPic156(x)
  local pf = sym(x, "StatsScreen_PlaceFrontpic")
  if not pf then return nil end
  local ops = H.decode(x, pf.bank, pf.address, 80, true)
  local at = {}
  for i, o in ipairs(ops) do at[o.pc] = i end
  local out = { noMirror = {} }
  for i, o in ipairs(ops) do
    local j = ops[i + 1]
    if o.op == 0xFE and j and j.op == 0x28 then
      local d = j.b1 >= 128 and j.b1 - 256 or j.b1
      local k = at[j.pc + 2 + d]
      local a, b = k and ops[k], k and ops[k + 1]
      if a and b and a.op == 0xAF and b.op == 0xEA then out.noMirror[o.b1] = true end
    end
  end
  return out
end
M._statsPic156 = statsPic156

function M.register(T)
  T.readers.dexList156 = dexList156
  T.readers.dexOption156 = dexOption156
  T.readers.dexArea156 = dexArea156
  T.readers.statsPic156 = statsPic156
end

return M
