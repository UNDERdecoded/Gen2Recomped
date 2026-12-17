-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 158: THE HALL OF FAME RUN FRAME BY FRAME FROM THE PLAYER'S ROM.
--
-- The port showed Gen 2 players Red's Hall of Fame (src/ui/HallOfFame.lua:
-- pokered's LEVEL / TYPE box, "HALL OF FAME" banner, MONEY box).  The Gen 2
-- cartridges do something else: the mon's back pic slides in, then its front
-- pic, "New Hall of Famer!" over a box with the dex number, species, gender,
-- nickname, level and ID; after the party the player's back pic and front
-- pic, the name / ID / PLAY TIME box, the seen / owned lines (a button
-- prompt) and PROF.OAK's rating (two more button waits).
--
-- hof158 / hofPC158 (all five): the cartridge's own routine run in the r156
-- frame runner (src/import/Gen2Screens156.lua) on an invented one-mon party
-- -- AnimateHallOfFame for the induction, _HallOfFamePC for the PC's HALL OF
-- FAME row -- with the sprite engine and the letter delay live (wOptions =
-- medium text, the field's wTextboxFlags).  Two runs on different invented
-- mons; per frame the PPU's BG map (all 32 x 32), SCX / SCY and the BG
-- palettes are kept:
--   states     BG map states, each the cells that changed from the one
--              before ("cccttaa" hex groups: cell 0-1023, tile, attr)
--   timeline   { n, state, scx, scy, pal } runs of frames
--   pals       BG palette sets (8 x 4 colours, "rrggbb" hex)
--   tiles/pool the tiles the states use, minus the pics' cells
--   pics       { from, to, cell, w, h, who ("mon" / "player"), side
--              ("front" / "back") }: where the cartridge placed a pic
--              (PlaceGraphic's hl / bc) and the frames it stays up
--   fields     { from, to, cell, kind, digits, zeros, left }: what the
--              cartridge printed there (PrintNum / PlaceString / PrintLevel,
--              told apart by the invented values put in: "dexno", "species",
--              "nick", "level", "id", "player", "playerId", "hours",
--              "minutes", "seen", "owned"), and the frames it stays up
--   gender     { cell, male, female } the cell the two runs' genders differ
--              in, and its two tile codes
--   monFrames  the frames one mon takes (AnimateHOFMonEntrance to the next);
--              monAt its first frame; playerAt HOF_AnimatePlayerPic's frame
--   waits      the frames the cartridge waits for A / B on (PromptButton,
--              JoyWaitAorB, WaitButton, WaitPressAorB_BlinkCursor)
-- Nothing here holds cartridge data.  The joypad bits are the Game Boy's
-- (A 1, B 2).
local H = require("src.import.Gen2Parity133")._h
local S = require("src.import.Gen2Screens155")
local F6 = require("src.import.Gen2Screens156")
local sym = H.sym

local M = {}

local hex = S._hex
local function ram(x, ...) local s = S._ramSym(x, ...) return s and s.address end

local function hookKey(cpu, w)
  if w.address < 0x4000 then return cpu.hooks, w.address end
  return cpu.bankHooks, w.bank * 65536 + w.address
end

local function unhook(x, cpu, n)
  local w = sym(x, n)
  if not w then return end
  local t, k = hookKey(cpu, w)
  t[k] = nil
end

-- run `fn(cpu)` each time the routine is entered, then the routine itself
-- (a native hook already there runs in its place, as before)
local function trap(x, cpu, n, fn)
  local w = sym(x, n)
  if not w then return false end
  local t, k = hookKey(cpu, w)
  local prev = t[k]
  local function hit(c)
    fn(c)
    if prev then prev(c) return end
    t[k] = nil
    c:step()
    t[k] = hit
  end
  t[k] = hit
  return true
end
M._trap = trap

local function put(mem, a, bytes)
  if not a then return end
  for i, b in ipairs(bytes) do mem[a + i - 1] = b end
end

-- the invented RAM of one run.  v: { species, level, id, dvs (2 bytes),
-- nick (codes), seen, owned }
local NAME = { 0x82, 0x84, 0x83, 0x91, 0x88, 0x82, 0x50 } -- invented player name
local function inventedRam(x, v)
  local mem = {}
  local function set(n, bytes) put(mem, ram(x, n), bytes) end
  set("hWY", { 0x90 }) set("hWX", { 7 })
  set("wOptions", { 3 }) set("wTextboxFlags", { 1 }) set("wSpriteUpdatesEnabled", { 1 })
  set("wTimeOfDayPal", { 1 })
  local pc = ram(x, "wPartyCount")
  if pc then
    mem[pc] = 1
    local sp = ram(x, "wPartySpecies") or pc + 1
    mem[sp], mem[sp + 1] = v.species, 0xFF
  end
  local m1 = ram(x, "wPartyMon1")
  if m1 then mem[m1] = v.species end
  set("wPartyMon1ID", { math.floor(v.id / 256), v.id % 256 })
  set("wPartyMon1DVs", v.dvs)
  set("wPartyMon1Level", { v.level })
  local nick = {}
  for i, c in ipairs(v.nick) do nick[i] = c end
  nick[#nick + 1] = 0x50
  set("wPartyMonNicknames", nick)
  set("wPlayerName", NAME)
  set("wPlayerID", { math.floor(v.pid / 256), v.pid % 256 })
  set("wGameTimeHours", { 0, v.hours })
  set("wGameTimeMinutes", { v.minutes })
  set("wHallOfFameCount", { 1 })
  local seenA, ownA = ram(x, "wPokedexSeen"), ram(x, "wPokedexCaught")
  local function bits(a, n)
    if not a then return end
    for i = 0, n - 1 do
      local o = a + math.floor(i / 8)
      mem[o] = (mem[o] or 0) + 2 ^ (i % 8)
    end
  end
  bits(seenA, v.seen) bits(ownA, v.owned)
  -- the window stack the menu code pushes into (Init sets it; RAM is zero here)
  local ws = ram(x, "wWindowStackPointer")
  local top = ram(x, "wWindowStackBottom", "sWindowStackTop")
  if ws and top then mem[ws], mem[ws + 1] = top % 256, math.floor(top / 256) end
  return mem
end
M._inventedRam = inventedRam

local WAITS = { "PromptButton", "JoyWaitAorB", "WaitButton", "WaitPressAorB_BlinkCursor" }

-- the vblank interrupt: PrintLetterDelay waits on wTextDelayFrames, which
-- only the vblank interrupt counts down (it does not call DelayFrame unless
-- A / B is held), so a frame is given after `period` instructions spent
-- inside it (the only wait loop of this kind these screens reach)
local function vblankIrq(x, cpu, period)
  local df, pl = sym(x, "DelayFrame"), sym(x, "PrintLetterDelay")
  if not (df and pl and pl.address < 0x4000) then return end
  local lo, hi = pl.address, pl.address + 0x40
  local step0 = cpu.step
  local since = 0
  cpu.step = function(self)
    local pc = self.pc
    if pc >= lo and pc < hi then
      since = since + 1
      if since > period then
        since = 0
        local hk = self.hooks[df.address]
        if hk then self:push(pc) hk(self) return end
      end
    end
    return step0(self)
  end
end
M._vblankIrq = vblankIrq

-- one frame-by-frame run of `entry` on `mem`.  -> the per-frame record
local function record(x, entry, mem, v, pre, stubs, inputAt)
  local tmB = S._bases(x)
  if not tmB then return nil, "symbols" end
  local frames = {}
  local calls = {}
  local waits = {}
  local pressAt, inWait
  local nextSpecies = false
  local curF = 0
  local tdf = ram(x, "wTextDelayFrames")
  local function cellOf(c) return c.h * 256 + c.l - tmB end
  local dbg = (x.opts156 or {}).dbg158
  local cap = tonumber((x.opts156 or {}).cap158) or 2400
  local cpu, why, n = F6._runFrames(x, entry, mem, cap, {
    input = function(f)
      if pressAt and f == pressAt then return 1 end
      return inputAt and inputAt[f] or 0
    end,
    setup = function(c)
      for _, nm in ipairs({ "InitSpriteAnimStruct", "ClearSpriteAnims2", "ClearSpriteAnims", "UpdateSprites",
          "PrintLetterDelay" }) do unhook(x, c, nm) end
      vblankIrq(x, c, 2000)
      -- rLY counts (CopyTilemapAtOnce waits on it)
      local read0, ly = c.read, 0
      c.read = function(self, a)
        if a == 0xFF44 then ly = (ly + 1) % 154 return ly end
        return read0(self, a)
      end
      for _, nm in ipairs(pre or {}) do
        local w = sym(x, nm)
        if w then S._call(c, w, 4000000) end
      end
      -- the save itself (SRAM copies: nothing on screen) and what follows the
      -- induction (the credits) return at once
      for _, nm in ipairs(stubs or {}) do
        local w = sym(x, nm)
        if w then local t, k = hookKey(c, w) t[k] = function(c2) c2.pc = c2:pop() end end
      end
      trap(x, c, "PlayMusic", function() calls[#calls + 1] = { f = curF, kind = "music" } end)
      trap(x, c, "AnimateHOFMonEntrance", function() calls[#calls + 1] = { f = curF, kind = "mon" } end)
      trap(x, c, "HOF_AnimatePlayerPic", function() calls[#calls + 1] = { f = curF, kind = "player" } end)
      trap(x, c, "GetBasePokemonName", function() nextSpecies = true end)
      local function rd(c2, a, k) local o = {} for i = 0, k - 1 do o[#o + 1] = c2:read(a + i) end return o end
      trap(x, c, "PrintNum", function(c2)
        local de = c2.d * 256 + c2.e
        calls[#calls + 1] = { f = curF, kind = "num", cell = cellOf(c2), b = c2.b, c = c2.c, src = rd(c2, de, 3),
          dest = c2.h * 256 + c2.l }
      end)
      trap(x, c, "PlaceString", function(c2)
        local de = c2.d * 256 + c2.e
        calls[#calls + 1] = { f = curF, kind = "str", cell = cellOf(c2), src = rd(c2, de, 11), species = nextSpecies,
          from = de }
        nextSpecies = false
      end)
      for _, nm in ipairs({ "PlayMonCry", "_PlayMonCry", "PlayCry" }) do
        trap(x, c, nm, function() local l = calls[#calls] if not (l and l.kind == "cry" and l.f == curF) then calls[#calls + 1] = { f = curF, kind = "cry" } end end)
      end
      trap(x, c, "Rate", function() calls[#calls + 1] = { f = curF, kind = "rate" } end)
      trap(x, c, "PrintText", function() calls[#calls + 1] = { f = curF, kind = "text" } end)
      trap(x, c, "PrintLevel", function(c2) calls[#calls + 1] = { f = curF, kind = "lvl", cell = cellOf(c2) } end)
      -- PlaceGraphic (a predef): hl = the pic's top-left cell, b / c = its size
      trap(x, c, "PlaceGraphic", function(c2)
        calls[#calls + 1] = { f = curF, kind = "pic", cell = cellOf(c2), w = c2.c, h = c2.b }
      end)
      for _, nm in ipairs(WAITS) do
        trap(x, c, nm, function()
          if inWait then return end
          inWait = true
          waits[#waits + 1] = curF
          pressAt = curF + 8
        end)
      end
    end,
    onFrame = function(c, m, f)
      curF = f
      if x.onFrame158 then x.onFrame158(c, m, f, entry) end
      if dbg and f % 100 == 0 then print("rec158", entry, f, os.clock()) end
      if tdf and (m[tdf] or 0) > 0 then m[tdf] = m[tdf] - 1 end
      if pressAt and f > pressAt then pressAt, inWait = nil, nil end
      local tm, at = {}, {}
      for i = 0, 1023 do tm[i] = c.ram[0x9800 + i] or 0 at[i] = c.vram1[0x9800 + i] or 0 end
      local function h8(nm) local a = ram(x, nm) return a and (m[a] or 0) or 0 end
      frames[f] = { tm = tm, at = at, scx = h8("hSCX"), scy = h8("hSCY"), pal = F6._pals(x, c, m) }
      -- the tiles as they stand this frame (a later frame may reuse ids)
      frames[f].tileBytes = {}
      for i = 0, 1023 do
        local key = (math.floor(at[i] / 8) % 2 == 1 and 256 or 0) + tm[i]
        if not frames[f].tileBytes[key] then
          local t = tm[i]
          local lcdc = c.ram[0xFF40] or 0
          if lcdc < 0x80 then lcdc = 0xE3 end
          local base = lcdc % 32 >= 16 and (0x8000 + t * 16)
            or (t < 0x80 and 0x9000 + t * 16 or 0x8800 + (t - 0x80) * 16)
          local src = key >= 256 and c.vram1 or c.ram
          local bb = {}
          for b = 0, 15 do bb[b + 1] = src[base + b] or 0 end
          frames[f].tileBytes[key] = hex(bb)
        end
      end
    end,
  })
  if not cpu then return nil, why end
  return { frames = frames, n = n or #frames, calls = calls, waits = waits }
end
M._record = record

-- the cell's text value read back: digits of a number, a name's codes
local function numVal(src, b)
  local bytes = b % 16
  local v = 0
  for i = 1, math.max(1, bytes) do v = v * 256 + (src[i] or 0) end
  return v
end

-- which invented value a PrintNum / PlaceString printed (`buf`: PrintNum
-- destinations outside the tile map -> what was printed there)
local function classify(call, v, buf)
  if call.kind == "str" and buf and call.from and buf[call.from] then return buf[call.from] end
  if call.kind == "num" then
    local val = numVal(call.src, call.b)
    local map = { [v.species] = "dexno", [v.level] = "level", [v.id] = "id", [v.pid] = "playerId",
      [v.hours] = "hours", [v.minutes] = "minutes", [v.seen] = "seen", [v.owned] = "owned", [v.famer or -1] = "famer" }
    return map[val]
  elseif call.kind == "str" then
    if call.species then return "species" end
    local function same(codes)
      for i, cc in ipairs(codes) do if call.src[i] ~= cc then return false end end
      return true
    end
    if same(v.nick) and call.src[#v.nick + 1] == 0x50 then return "nick" end
    if same(NAME) then return "player" end
  end
  return nil
end

-- two runs -> the imported shape (see the top of the file)
local function build(x, A, B, va, vb)
  local P = F6._newPool()
  local tiles = {}
  local states, timeline, pals, palIdx = {}, {}, {}, {}
  local prev
  local nA = A.n
  -- pics: PlaceGraphic calls, live while the block's first tile stays put
  local pics = {}
  local segs = {}
  for _, c in ipairs(A.calls) do
    if c.kind == "mon" or c.kind == "player" then segs[#segs + 1] = c end
  end
  local function whoAt(f)
    local w = "mon"
    for _, sg in ipairs(segs) do if sg.f <= f then w = sg.kind end end
    return w
  end
  local function bgCell(cell) return math.floor(cell / 20) * 32 + cell % 20 end
  for _, c in ipairs(A.calls) do
    if c.kind == "pic" and c.cell >= 0 and c.cell < 360 and c.w >= 5 and c.w <= 7 then
      local fr = A.frames[math.max(1, c.f)]
      local first = bgCell(c.cell)
      local f0 = c.f
      local _ = first
      local pic = { from = f0, cell = c.cell, w = c.w, h = c.h, who = whoAt(c.f), side = c.w >= 7 and "front" or "back" }
      pic.to = nA
      if #pics > 0 then pics[#pics].to = math.min(pics[#pics].to, c.f - 1) end
      pics[#pics + 1] = pic
      local _ = fr
    end
  end
  -- a cell inside a pic live on frame f
  local function inPic(f, cell)
    local r, col = math.floor(cell / 32), cell % 32
    for _, p in ipairs(pics) do
      if f >= p.from and f <= p.to then
        local pr, pcol = math.floor(p.cell / 20), p.cell % 20
        if r >= pr and r < pr + p.h and col >= pcol and col < pcol + p.w then return true end
      end
    end
    return false
  end
  -- fields
  local fields = {}
  local lastLvl
  local buf = {}
  for _, c in ipairs(A.calls) do
    if c.kind == "lvl" then lastLvl = c end
    if c.kind == "num" and not (c.cell >= 0 and c.cell < 360) then buf[c.dest] = classify(c, va) end
    if (c.kind == "num" or c.kind == "str") and c.cell >= 0 and c.cell < 360 then
      local kind = classify(c, va, buf)
      local fromBuf = c.kind == "str" and c.from and buf[c.from]
      if kind then
        local fd = { from = c.f, cell = c.cell, kind = kind }
        if fromBuf then
          -- a number inside a line of text (text_ram): the rest of the line
          -- follows it, so it moves with the number's length (lenA = the
          -- invented number's)
          fd.digits, fd.left, fd.tail = 3, true, true
          fd.lenA = #tostring(va[kind] or 0)
        elseif c.kind == "num" then
          fd.digits = c.c % 16 > 0 and c.c % 16 or c.c
          fd.zeros = math.floor(c.b / 128) % 2 == 1
          fd.left = math.floor(c.b / 64) % 2 == 1
        else
          -- a name: the cells the invented one took, and the blank cells
          -- after it up to ten (not over the box's border)
          local n = 0
          while n < 10 and c.src[n + 1] and c.src[n + 1] ~= 0x50 do n = n + 1 end
          fd.digits, fd.lenA = 10, n
        end
        fields[#fields + 1] = fd
      end
    end
  end
  -- a field stays up while its first cell keeps what was printed
  for _, fd in ipairs(fields) do
    local first = bgCell(fd.cell)
    local want
    fd.to = nA
    -- what the cell held before the print; the first frame it shows
    -- something else is the printed tile
    local before = A.frames[fd.from - 1] and A.frames[fd.from - 1].tm[first] or 0
    for f = math.max(1, fd.from), nA do
      local F = A.frames[f]
      if F then
        if want == nil then
          if F.tm[first] ~= before and F.tm[first] ~= 0x7F then want = F.tm[first] fd.from = f end
        elseif F.tm[first] ~= want then fd.to = f - 1 break end
      end
    end
  end
  -- a name's width: its invented length, then blank cells up to ten
  for _, fd in ipairs(fields) do
    if fd.lenA and not fd.tail then
      local F = A.frames[math.min(nA, (fd.from or 1) + 1)]
      local w = fd.lenA
      local row = math.floor(fd.cell / 20)
      while F and w < 10 and (fd.cell + w) % 20 > 0 and math.floor((fd.cell + w) / 20) == row
          and F.tm[bgCell(fd.cell + w)] == 0x7F do w = w + 1 end
      fd.digits = w
    end
  end
  local function inField(f, cell)
    local r, col = math.floor(cell / 32), cell % 32
    if r >= 18 or col >= 20 then return false end
    local c20 = r * 20 + col
    for _, fd in ipairs(fields) do
      if f >= fd.from and f <= fd.to and c20 >= fd.cell and c20 < fd.cell + (fd.tail and fd.lenA or fd.digits)
          and math.floor(c20 / 20) == math.floor(fd.cell / 20) then return true end
    end
    return false
  end
  -- the gender cell: a cell the two runs differ in that no field / pic explains
  local gender
  for f = 1, math.min(nA, B.n) do
    local Fa, Fb = A.frames[f], B.frames[f]
    if Fa and Fb and whoAt(f) == "mon" then
      for i = 0, 18 * 32 - 1 do
        if Fa.tm[i] ~= Fb.tm[i] and i % 32 < 20 and not inPic(f, i) and not inField(f, i) then
          gender = gender or { cell = math.floor(i / 32) * 20 + i % 32, male = Fa.tm[i], female = Fb.tm[i], from = f }
        end
      end
    end
  end
  if gender then
    local first = bgCell(gender.cell)
    gender.to = nA
    for f = gender.from, nA do
      local F = A.frames[f]
      if F and F.tm[first] ~= gender.male then gender.to = f - 1 break end
    end
    local Fa = A.frames[gender.from]
    if Fa and Fa.tileBytes[gender.male] then
      local h = Fa.tileBytes[gender.male]
      if not P.idx[h] then P.pool[#P.pool + 1] = h P.idx[h] = #P.pool end
      gender.maleTile = P.idx[h]
    end
    -- the female code's tile
    local Fb = B.frames[gender.from]
    if Fb then
      local k = gender.female
      if Fb.tileBytes[k] and not Fb.tileBytes[k]:match("^0+$") then
        local h = Fb.tileBytes[k]
        if not P.idx[h] then P.pool[#P.pool + 1] = h P.idx[h] = #P.pool end
        gender.femaleTile = P.idx[h]
      end
    end
  end
  -- states and the timeline
  local cur = {}
  for i = 0, 1023 do cur[i] = -1 end
  local stateOf = {}
  local f = 1
  while f <= nA do
    local F = A.frames[f]
    if F then
      local diff = {}
      local any = false
      for i = 0, 1023 do
        local t, a = F.tm[i], F.at[i]
        if inPic(f, i) or inField(f, i) or (gender and f >= gender.from and f <= gender.to
            and i == bgCell(gender.cell)) then t, a = 0x7F, 0 end
        local code = t * 256 + a
        if cur[i] ~= code then
          diff[#diff + 1] = string.format("%03x%02x%02x", i, t, a)
          cur[i] = code
          any = true
          local key = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
          local h = F.tileBytes[key]
          if h and not h:match("^0+$") then
            if not P.idx[h] then P.pool[#P.pool + 1] = h P.idx[h] = #P.pool end
            -- the same id may hold different pixels in another state: per state
          end
        end
      end
      if any or #states == 0 then
        -- the tiles this state needs (by id, this frame's pixels)
        local need = {}
        for i = 0, 1023 do
          local code = cur[i]
          local t, a = math.floor(code / 256), code % 256
          local key = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
          local h = F.tileBytes[key]
          if h and not h:match("^0+$") then need[key] = P.idx[h] end
          if h and not P.idx[h] and not h:match("^0+$") then P.pool[#P.pool + 1] = h P.idx[h] = #P.pool need[key] = #P.pool end
        end
        local tk = {}
        for k, idx in pairs(need) do tk[#tk + 1] = k * 65536 + idx end
        table.sort(tk)
        local tkh = {}
        for _, v in ipairs(tk) do tkh[#tkh + 1] = string.format("%03x%04x", math.floor(v / 65536), v % 65536) end
        states[#states + 1] = { d = table.concat(diff), t = table.concat(tkh) }
      end
      local pk = {}
      for i = 1, 32 do local p = F.pal[i] pk[i] = string.format("%02x%02x%02x", p[1], p[2], p[3]) end
      local ph = table.concat(pk)
      -- (palettes never written: the run's WRAM is zero -- "" = the app's default)
      if ph:match("^0+$") then ph = "" end
      if not palIdx[ph] then pals[#pals + 1] = ph palIdx[ph] = #pals end
      local st = #states
      local last = timeline[#timeline]
      if last and last.state == st and last.scx == F.scx and last.scy == F.scy and last.pal == palIdx[ph] then
        last.n = last.n + 1
      else
        timeline[#timeline + 1] = { n = 1, state = st, scx = F.scx, scy = F.scy, pal = palIdx[ph] }
      end
    end
    f = f + 1
  end
  local cries, ratingAt, rateF = {}, nil, nil
  local musicAt
  local nText = 0
  for _, c in ipairs(A.calls) do
    if c.kind == "cry" then cries[#cries + 1] = c.f end
    if c.kind == "music" then
      local firstMon
      for _, sg in ipairs(segs) do if sg.kind == "mon" then firstMon = firstMon or sg.f end end
      if firstMon and c.f <= firstMon then musicAt = c.f end
    end
    if c.kind == "rate" and not rateF then rateF = c.f end
    if c.kind == "text" and rateF and c.f >= rateF then
      nText = nText + 1
      if nText == 2 and not ratingAt then ratingAt = c.f end
    end
  end
  local ratingResume
  for _, w in ipairs(A.waits) do
    if ratingAt and w >= ratingAt and not ratingResume then ratingResume = w + 9 end
  end
  local monAt, playerAt, nextMon
  for _, sg in ipairs(segs) do
    if sg.kind == "mon" and not monAt then monAt = sg.f end
    if sg.kind == "player" and not playerAt then playerAt = sg.f end
  end
  return {
    states = states, timeline = timeline, pals = pals, pool = P.pool, pics = pics, fields = fields,
    gender = gender, monAt = monAt, playerAt = playerAt, monFrames = monAt and playerAt and (playerAt - monAt) or nil,
    waits = A.waits, frames = nA, _ = nextMon, cries = cries, musicAt = musicAt, ratingAt = ratingAt, ratingResume = ratingResume,
  }
end
M._build = build


-- PROF.OAK's rating lines by the number owned: the cartridge's `Rate` run
-- for each count (seen = owned = n) with PrintText stubbed to note what it
-- would print; the last PrintText is the rating line.  -> { { from = n,
-- text } ... } (a new entry where the line changes)
local function ratings(x)
  local rate = sym(x, "Rate")
  if not rate then return nil end
  local text = require("src.import.Gen2Parity146")._text
  local caught, seen = ram(x, "wPokedexCaught"), ram(x, "wPokedexSeen")
  if not caught then return nil end
  local out, lastKey = {}, nil
  local cache = {}
  for n = 0, 255 do
    local mem = {}
    for i = 0, n - 1 do
      for _, a in ipairs({ caught, seen }) do
        if a then local o = a + math.floor(i / 8) mem[o] = (mem[o] or 0) + 2 ^ (i % 8) end
      end
    end
    local cpu = S._boot(x, mem, true)
    local said = {}
    local function hk(nm, fn)
      local w = sym(x, nm)
      if not w then return end
      local t, k = hookKey(cpu, w)
      t[k] = fn
    end
    hk("PrintText", function(c) said[#said + 1] = { c.bank, c.h * 256 + c.l } c.pc = c:pop() end)
    for _, nm in ipairs({ "JoyWaitAorB", "WaitSFX", "PlaySFX", "PlayMusic", "WaitButton", "PromptButton", "DelayFrames", "DelayFrame" }) do
      hk(nm, function(c) c.pc = c:pop() end)
    end
    S._call(cpu, rate, 3000000)
    local last = said[#said]
    if last then
      local key = last[1] * 65536 + last[2]
      if key ~= lastKey then
        cache[key] = cache[key] or text(x, last[2] < 0x4000 and 0 or last[1], last[2]) or false
        if cache[key] then out[#out + 1] = { from = n, text = cache[key] } end
        lastKey = key
      end
    end
  end
  return #out > 0 and out or nil
end
M._ratings = ratings

local VA = { famer = 1, species = 155, level = 30, id = 45799, pid = 31416, dvs = { 0xAB, 0xCD }, nick = { 0x80, 0x80, 0x80 },
  hours = 12, minutes = 34, seen = 7, owned = 5 }
local VB = { famer = 1, species = 152, level = 47, id = 4321, pid = 31416, dvs = { 0x05, 0xCD }, nick = { 0x81, 0x81, 0x81, 0x81, 0x81 },
  hours = 12, minutes = 34, seen = 7, owned = 5 }

-- (Polished: the run on the invented party ends in its BSOD error screen;
-- Prism: its HallOfFame halts waiting for an interrupt-driven screen the
-- frame runner does not give.  Neither is read -- the port keeps its old
-- Hall of Fame there.)
local SKIP = { polishedcrystal = true, prism = true }

local function hof158(x)
  if SKIP[x.version] then return nil end
  if not (sym(x, "AnimateHallOfFame") and sym(x, "HOF_AnimatePlayerPic")) then return nil end
  -- HallOfFame itself: the music fading, SAVING RECORD..., the induction
  local stubs = { "SaveGameData", "Credits" }
  local A, why = record(x, "HallOfFame", inventedRam(x, VA), VA, nil, stubs)
  if not A then return { error = tostring(why) } end
  local B = record(x, "HallOfFame", inventedRam(x, VB), VB, nil, stubs)
  if not B then return { error = "run B" } end
  local out = build(x, A, B, VA, VB)
  if not (out.monAt and out.playerAt and #out.pics > 0) then return { error = "shape" } end
  out.ratings = ratings(x)
  return out
end
M._hof158 = hof158

-- the PC's HALL OF FAME row: _HallOfFamePC on the one-team record HallOfFame
-- leaves (GetHallOfFameParty / AddHallOfFameEntry first); A is pressed on
-- frame PRESS, so frames 1 .. PRESS - 1 are one mon's screen (holdAt: the
-- frame it waits on -- the cartridge polls the joypad itself: A next mon,
-- B out)
local PRESS = 90
local function hofPC158(x)
  if SKIP[x.version] then return nil end
  if not sym(x, "_HallOfFamePC") then return nil end
  local pre = { "GetHallOfFameParty", "AddHallOfFameEntry" }
  local press = { [PRESS] = 1 }
  local A, why = record(x, "_HallOfFamePC", inventedRam(x, VA), VA, pre, nil, press)
  if not A then return { error = tostring(why) } end
  local B = record(x, "_HallOfFamePC", inventedRam(x, VB), VB, pre, nil, press)
  if not B then return { error = "run B" } end
  A.n, B.n = PRESS - 1, PRESS - 1
  local out = build(x, A, B, VA, VB)
  out.holdAt = PRESS - 1
  out.ratings = nil
  if #out.pics == 0 then return { error = "shape" } end
  return out
end
M._hofPC158 = hofPC158

-- saveSep158 (Gold / Silver / Crystal): the separator between the hours and
-- the minutes in the save box (Crystal's charmap <COLON>, a colon with
-- smaller dots, which no font sequence names -- round 145 drew ":").  The
-- box drawn by the cartridge (DisplaySaveInfoOnSave / ..OnContinue) on 12:34;
-- the cell between "12" and "34" read back: { code, tile (2bpp hex) }
local function saveSep158(x)
  if x.version ~= "gold" and x.version ~= "silver" and x.version ~= "crystal" then return nil end
  local s = sym(x, "DisplaySaveInfoOnSave") or sym(x, "DisplaySaveInfoOnContinue")
  local tmB = S._bases(x)
  if not (s and tmB) then return nil end
  local mem = {}
  put(mem, ram(x, "wGameTimeHours"), { 0, 12 })
  put(mem, ram(x, "wGameTimeMinutes"), { 34 })
  put(mem, ram(x, "wPlayerName"), NAME)
  put(mem, ram(x, "wStatusFlags"), { 1 })
  local cpu = S._boot(x, mem)
  cpu.d, cpu.e = 0, 0
  S._call(cpu, s, 2000000)
  -- the digits are the font's 0-9 run: "1" "2" sep "3" "4"
  for i = 0, 355 do
    local a, b, c, d, e = mem[tmB + i], mem[tmB + i + 1], mem[tmB + i + 2], mem[tmB + i + 3], mem[tmB + i + 4]
    if a and b and d and e and b == a + 1 and d == a + 2 and e == a + 3 and c and (c < a or c > a + 9) then
      local base = c < 0x80 and (0x9000 + c * 16) or (0x8800 + (c - 0x80) * 16)
      local bb = {}
      for k = 0, 15 do bb[k + 1] = cpu.ram[base + k] or 0 end
      return { code = c, tile = hex(bb) }
    end
  end
  return nil
end
M._saveSep158 = saveSep158

function M.register(T)
  T.readers.saveSep158 = saveSep158
  T.readers.hof158 = hof158
  T.readers.hofPC158 = hofPC158
end

return M
