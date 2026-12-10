-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BOOT AND THE FILE SCREENS AS THE CARTRIDGE DRAWS THEM (round 102).
--
-- What the GBA does from power-on (traced by running its own code in
-- FrontRun's interpreter, round 102):
--   * task 0 (0x0800D4F1, states at 0x03000BFC): the Nintendo / Capcom logos
--     (a fade from white, 60 frames, a fade to black), then the shared title
--     ("A Link to the Past" + "Four Swords", (C)2002 Nintendo: a fade from
--     black, 120 frames -- the timer 0x0800D610 reads no key at all -- a fade
--     to white), then task 8: CHOOSE A FILE. No PRESS START, no attract mode:
--     the title moves on by itself and CHOOSE A FILE waits for ever.
--   * sounds: M4A songs through m4aSongNumStart 0x08134708 (callers
--     0x0800D499 / 0x0800D4AD / 0x0800D413): BGM 403 as CHOOSE A FILE fades
--     in, 400 on CHOOSE A GAME, 429 / 434 the Four Swords half; effects 61
--     (cursor), 62 (open a screen / START to END), 67 (the panels slide),
--     147 (a letter, END, a choice), 148 (B: delete), 65 (a typed letter of
--     a message).
--   * ENTER A NAME: 13 x 5 letters on two pages (ABC / abc: A-Z, accented
--     capitals, punctuation, digits; a-z and accented small letters), drawn by
--     the cartridge's font into BG1 (8 x 16 cells at x 16 + 16 * column,
--     y 45 + 16 * row); the buttons ABC / abc / <- / END under columns 0-2 /
--     3-6 / 7-9 / 10-12 (END goes back up to column 10); the cursor wraps
--     through the button row; six letters (8 x 16 OBJs at x 30 + 8 * i) --
--     a seventh replaces the sixth; B and <- delete the last one; START puts
--     the cursor on END; END saves ("Now saving... Do not turn power off.")
--     -- with no name it goes back to CHOOSE A FILE and the file stays empty.
--   * CHOOSE A FILE, a used file: the name on its plate, the hearts (BG1
--     tiles, one a heart), the ALttP and Four Swords Links, the Four Swords
--     counters, OPTIONS.
--   * CHOOSE A GAME -> Four Swords alone: "This is a Multi-Pak multiplayer
--     game." with the diagram and a typed message (connect the systems, turn
--     the power off and on); A goes on to the Four Swords half's title.
--
-- What is kept from the run (the import, F.extract): pictures of the
-- screens drawn by FrontPpu from the cartridge's VRAM / palettes / OAM /
-- registers (with the parts the runtime draws itself left out), the glyphs
-- of both letter pages, the cursor / caret / lit buttons / heart, the fade
-- level of every boot frame (from the palettes the cartridge wrote), the
-- message box of the Multi-Pak screen every 4 frames. Nothing of it ships:
-- it is made from the player's ROM at import.
--
-- OURS: the screens change without the cartridge's slides (panels, cards);
-- one file (the launcher slot; files 2 / 3, COPY, ERASE, OPTIONS shown, not
-- active); the hearts of a used file are its heart containers, all full; the
-- Four Swords title is its last frame (no sword animation) and START there
-- opens the port's Four Swords (online / solo), not the cartridge's link
-- check.

local FR = require("src.zelda.alttp.FrontRun")
local PPU = require("src.zelda.alttp.FrontPpu")

local F = {}

F.FILES = { info = "data/generated/alttp_front102.lua", img = "assets/generated/alttp/front102.bin" }

-- the run (GBA keys: A 1, B 2, START 8, RIGHT 16, LEFT 32, UP 64, DOWN 128)
F.PLAN = {
  keys = { [424] = 1, [500] = 1, [520] = 8, [540] = 1, [960] = 1, [1160] = 128, [1180] = 1, [1800] = 1, [1900] = 1, [2000] = 8 },
  shots = { [60] = "logo", [200] = "title", [419] = "fileEmpty", [484] = "name", [560] = "saving",
            [820] = "fileUsed", [2200] = "fsTitle" },
  boot = 345, multipak = { 1262, 1800, 4 }, last = 2200,
}
-- the small letters: A on the empty file, five times DOWN once the name
-- screen takes keys (the button row, ABC), RIGHT (abc), A
F.PLAN2 = { keys = { [424] = 1, [510] = 128, [520] = 128, [530] = 128, [540] = 128, [550] = 128, [560] = 16, [570] = 1 },
            shots = { [600] = "nameSmall" }, last = 600 }

-- CHOOSE A GAME's switch (traced, round 102b): any d-pad direction starts
-- a 14-frame card shuffle (BG0 / BG1 scroll and the corner OBJs move), then
-- the chosen card's BG takes priority 0 and the other is dimmed (BLDCNT $3F42
-- with A Link to the Past in front, $3F41 with Four Swords); presses during
-- the shuffle are ignored. The run keeps every frame of both shuffles.
F.PLAN3 = { keys = { [424] = 1, [500] = 1, [520] = 8, [540] = 1, [960] = 1, [1160] = 128, [1200] = 64 },
            shots = {}, last = 1220, a2f = { 1160, 1180 }, f2a = { 1200, 1220 }, rest = { 1158, 1196 } }

F.SFX = { cursor = 61, open = 62, slide = 67, letter = 147, delete = 148, type = 65 }
F.BGM = { files = 403, game = 400, multipak = 429, fsTitle = 434 }

-- the letters of each page (cell -> character; the port's name is UTF-8)
F.PAGES = {
  { "ABCDEFGHIJKLM", "NOPQRSTUVWXYZ", "ÀÂÄÆÇÈÉÊËÌÎÏÐ", "ÑÒÔÖŒÙÛÜ'-:!?", "0123456789,. " },
  { "abcdefghijklm", "nopqrstuvwxyz", "àâäæçèéêëìîïð", "ñòôöœùûü'-:!?", "0123456789,. " },
}
F.NAME_MAX = 6
F.BUTTON_COLS = { [0] = 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 4, 4, 4 }   -- column -> button (1-4)
F.BUTTON_UP = { 0, 3, 7, 10 }                                       -- button -> column
F.BUTTON_X = { 20, 73, 126, 179 }

local function utf8chars(s)
  local t = {}
  for ch in tostring(s or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do t[#t + 1] = ch end
  return t
end
F.chars = utf8chars

-- character -> page, row, column (first match)
local CELL = {}
for p, rows in ipairs(F.PAGES) do
  for r, line in ipairs(rows) do
    for c, ch in ipairs(utf8chars(line)) do
      if not CELL[ch] then CELL[ch] = { p, r - 1, c - 1 } end
    end
  end
end
function F.cell(ch) return CELL[ch] end
function F.charAt(page, row, col)
  local line = F.PAGES[page] and F.PAGES[page][row + 1]
  return line and utf8chars(line)[col + 1] or nil
end

-- OURS: the in-game messages' font is the ALttP half's; a name with
-- letters it has no glyph for is folded to plain ASCII there
local FOLD = { ["À"] = "A", ["Â"] = "A", ["Ä"] = "A", ["Æ"] = "AE", ["Ç"] = "C", ["È"] = "E", ["É"] = "E",
  ["Ê"] = "E", ["Ë"] = "E", ["Ì"] = "I", ["Î"] = "I", ["Ï"] = "I", ["Ð"] = "D", ["Ñ"] = "N", ["Ò"] = "O",
  ["Ô"] = "O", ["Ö"] = "O", ["Œ"] = "OE", ["Ù"] = "U", ["Û"] = "U", ["Ü"] = "U",
  ["à"] = "a", ["â"] = "a", ["ä"] = "a", ["æ"] = "ae", ["ç"] = "c", ["è"] = "e", ["é"] = "e", ["ê"] = "e",
  ["ë"] = "e", ["ì"] = "i", ["î"] = "i", ["ï"] = "i", ["ð"] = "d", ["ñ"] = "n", ["ò"] = "o", ["ô"] = "o",
  ["ö"] = "o", ["œ"] = "oe", ["ù"] = "u", ["û"] = "u", ["ü"] = "u" }
function F.fold(name)
  if name == nil then return nil end
  local out = {}
  for _, ch in ipairs(utf8chars(name)) do out[#out + 1] = FOLD[ch] or (#ch == 1 and ch or "?") end
  return table.concat(out)
end

-- ---------------------------------------------------------------------------
-- the import
-- ---------------------------------------------------------------------------
local function check(c, fmt, ...)
  if not c then error("ALttP import (front end, round 102): " .. fmt:format(...), 0) end
end

local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return a + b * 256 end

-- whole snapshots at the plan's frames, palettes up to palUpTo, message
-- boxes (rows y0..y1) at extra frames: one pass of the interpreter
function F.runCapture(rom, plan, palUpTo, extra)
  local out = { snaps = {}, pals = {}, extra = {} }
  local p2 = { keys = plan.keys, shots = {}, last = plan.last }
  local want = {}
  for f, n in pairs(plan.shots) do want[f] = n end
  for f = 0, plan.last do
    if want[f] or (palUpTo and f <= palUpTo) or (extra and extra[f]) then p2.shots[f] = tostring(f) end
  end
  local rows0, io0 = FR.oamRows, FR.ioRegs
  -- FR.boot calls oamRows at each shot's frame, in frame order
  local frames = {}
  for f in pairs(p2.shots) do frames[#frames + 1] = f end
  table.sort(frames)
  FR.oamRows = function(S)
    out._k = (out._k or 0) + 1
    local f = frames[out._k]
    if want[f] then out.snaps[want[f]] = PPU.capture(S) end
    if palUpTo and f <= palUpTo then
      local t = {}
      for i = 0, 0x3FF do t[#t + 1] = S.pal[i] or 0 end
      local parts = {}
      for i = 1, #t, 1024 do parts[#parts + 1] = string.char(unpack(t, i, math.min(#t, i + 1023))) end
      out.pals[f] = table.concat(parts)
    end
    if extra and extra[f] then out.extra[f] = PPU.capture(S) end
    return {}
  end
  FR.ioRegs = function() return {} end
  local ok, err = pcall(FR.boot, rom, p2)
  FR.oamRows, FR.ioRegs = rows0, io0
  check(ok, "the front end did not run: %s", tostring(err))
  return out
end

-- OAM indices of a snapshot matching pred(ob)
local function find(snap, pred)
  local set, list = {}, {}
  for _, ob in ipairs(PPU.objects(snap)) do
    if pred(ob) then set[ob.index] = true; list[#list + 1] = ob end
  end
  return set, list
end

-- a w x h piece of a full-width raw RGBA picture
local function crop(raw, rw, x, y, w, h)
  local t = {}
  for yy = y, y + h - 1 do t[#t + 1] = raw:sub((yy * rw + x) * 4 + 1, (yy * rw + x + w) * 4) end
  return table.concat(t)
end

local function nameObj(ob) return ob.w == 8 and ob.h == 16 and ob.pal == 4 and ob.tile <= 10 and ob.tile % 2 == 0 end

-- the glyph atlas of a letter page: 13 x 5 cells of 8 x 16, coloured with
-- OBJ palette 4 (the name's colours on the plates)
local function atlas(snap)
  local r = PPU.regs(snap)
  local b = r.bgs[1]
  local cb = math.floor(b.cnt / 4) % 4 * 0x4000
  local sb = math.floor(b.cnt / 256) % 32 * 0x800
  local pal = snap.pal
  local W, H = 13 * 8, 5 * 16
  local px = {}
  for i = 1, W * H do px[i] = "\0\0\0\0" end
  local function col(ci)
    local c = u16(pal, (256 + 4 * 16 + ci) * 2)
    local R, G, B = c % 32, math.floor(c / 32) % 32, math.floor(c / 1024) % 32
    return string.char(R * 8 + math.floor(R / 4), G * 8 + math.floor(G / 4), B * 8 + math.floor(B / 4), 255)
  end
  local count = 0
  for row = 0, 4 do
    for c = 0, 12 do
      for half = 0, 1 do
        local tx, ty = 3 + 2 * c, 6 + 2 * row + half
        local word = u16(snap.vram, sb + (ty * 32 + tx) * 2)
        local tile = word % 1024
        if tile ~= 0 then count = count + 1 end
        for y = 0, 7 do
          for x = 0, 7 do
            local v = snap.vram:byte(cb + tile * 32 + y * 4 + math.floor(x / 2) + 1) or 0
            local ci = (x % 2 == 1) and math.floor(v / 16) or v % 16
            if ci ~= 0 and tile ~= 0 then px[(row * 16 + half * 8 + y) * W + c * 8 + x + 1] = col(ci) end
          end
        end
      end
    end
  end
  return table.concat(px), W, H, count
end

-- the fade of a frame against a base palette: kind "w" / "b", level 0..1
local function fadeOf(p, base)
  local best
  for _, kind in ipairs({ "w", "b" }) do
    local num, den = 0, 0
    local comps = {}
    for i = 0, 511 do
      local c0, c1 = u16(base, i * 2), u16(p, i * 2)
      if c0 ~= 0 or c1 ~= 0 then
        for s = 0, 2 do
          local a = math.floor(c0 / 32 ^ s) % 32
          local b = math.floor(c1 / 32 ^ s) % 32
          comps[#comps + 1] = { a, b }
          if kind == "w" then num = num + (b - a) * (31 - a); den = den + (31 - a) ^ 2
          else num = num + (a - b) * a; den = den + a * a end
        end
      end
    end
    local f = den > 0 and math.max(0, math.min(1, num / den)) or 0
    local err = 0
    for _, ab in ipairs(comps) do
      local pred = kind == "w" and ab[1] + (31 - ab[1]) * f or ab[1] * (1 - f)
      err = err + (pred - ab[2]) ^ 2
    end
    if not best or err < best[3] then best = { kind, f, err } end
  end
  return best
end

-- the import: runs the cartridge's front end twice and keeps the pictures
function F.extract(rom, cache, tick)
  local S = require("src.zelda.alttp.Serialize")
  local mp = {}
  for f = F.PLAN.multipak[1], F.PLAN.multipak[2], F.PLAN.multipak[3] do mp[f] = true end
  local r1 = F.runCapture(rom, F.PLAN, F.PLAN.boot, mp)
  if tick then tick(1, 4) end
  local r2 = F.runCapture(rom, F.PLAN2)
  local gsFrames = {}
  for _, rg in ipairs({ F.PLAN3.a2f, F.PLAN3.f2a }) do for f = rg[1], rg[2] do gsFrames[f] = true end end
  for _, f in ipairs(F.PLAN3.rest) do gsFrames[f] = true end
  local r3 = F.runCapture(rom, F.PLAN3, nil, gsFrames)
  for _, n in pairs(F.PLAN.shots) do check(r1.snaps[n], "no %s screen", n) end
  check(r2.snaps.nameSmall, "no small-letter page")
  local blobs, info = {}, { images = {}, boot = {}, multipak = {} }
  local size = 0
  local function put(name, raw, w, h, x, y)
    check(#raw == w * h * 4, "%s: %d bytes for %dx%d", name, #raw, w, h)
    blobs[#blobs + 1] = raw
    info.images[name] = { off = size, w = w, h = h, x = x, y = y }
    size = size + #raw
  end
  local s = r1.snaps
  -- the boot's two pictures and the file screens
  put("logo", PPU.render(s.logo), 240, 160)
  put("title", PPU.render(s.title), 240, 160)
  put("fileEmpty", PPU.render(s.fileEmpty), 240, 160)
  -- ENTER A NAME: without the cursor, the caret and the name's letters
  local function nameSkip(snap)
    local skip = find(snap, function(ob)
      return nameObj(ob) or (ob.w == 16 and ob.h == 16 and ob.tile == 0x30) or (ob.w == 8 and ob.h == 8 and ob.y < 18 and ob.x >= 30)
    end)
    return skip
  end
  -- the buttons unlit (the runtime lights the one under the cursor)
  local function unlit(snap)
    local p = {}
    local set = find(snap, function(ob) return ob.y == 128 and ob.pal == 5 end)
    for k in pairs(set) do p[k] = 6 end
    return p
  end
  put("name", PPU.render(s.name, { skip = nameSkip(s.name), pal = unlit(s.name) }), 240, 160)
  put("nameSmall", PPU.render(r2.snaps.nameSmall, { skip = nameSkip(r2.snaps.nameSmall), pal = unlit(r2.snaps.nameSmall) }), 240, 160)
  put("saving", PPU.render(s.saving, { skip = nameSkip(s.saving) }), 240, 160)
  if tick then tick(2, 4) end
  -- the cursor, the caret, the lit buttons (palette 5)
  local _, curs = find(s.name, function(ob) return ob.w == 16 and ob.h == 16 and ob.tile == 0x30 end)
  check(#curs == 1, "the letter cursor")
  local raw = PPU.render(s.name, { only = { [curs[1].index] = true }, y0 = curs[1].y, y1 = curs[1].y + 16 })
  put("cursor", crop(raw, 240, curs[1].x, 0, 16, 16), 16, 16, curs[1].x, curs[1].y)
  local _, carets = find(s.saving, function(ob) return ob.w == 8 and ob.h == 8 and ob.y < 18 and ob.x >= 30 end)
  check(#carets >= 1, "the caret")
  local ca = carets[1]
  raw = PPU.render(s.saving, { only = { [ca.index] = true }, y0 = ca.y, y1 = ca.y + 8 })
  put("caret", crop(raw, 240, ca.x, 0, 8, 8), 8, 8, ca.x - 8, ca.y)   -- x: 32 + 8 * letters (one letter here)
  for i, bx in ipairs(F.BUTTON_X) do
    local set, bl = find(s.name, function(ob) return ob.y == 128 and ob.x >= bx and ob.x < bx + 40 end)
    check(#bl >= 1, "button %d", i)
    local pl = {}
    for k in pairs(set) do pl[k] = 5 end
    raw = PPU.render(s.name, { only = set, pal = pl, y0 = 128, y1 = 144 })
    put("button" .. i, crop(raw, 240, bx, 0, 40, 16), 40, 16, bx, 128)
  end
  -- the glyphs of both pages
  local a1, aw, ah, n1 = atlas(s.name)
  local a2, _, _, n2 = atlas(r2.snaps.nameSmall)
  check(n1 >= 100 and n2 >= 100, "the letter pages (%d / %d tiles)", n1, n2)
  put("glyphs1", a1, aw, ah); put("glyphs2", a2, aw, ah)
  -- CHOOSE A FILE, a used file: without the name and the hearts
  local fu = s.fileUsed
  local r = PPU.regs(fu)
  local b1 = r.bgs[1]
  local sb = math.floor(b1.cnt / 256) % 32 * 0x800
  local vram = { fu.vram:sub(1, sb) }
  local hx, hy
  local mapParts = {}
  for cell = 0, 1023 do
    local w = u16(fu.vram, sb + cell * 2)
    if w % 1024 == 1 then
      if not hx then
        local tx, ty = cell % 32, math.floor(cell / 32)
        hx, hy = (tx * 8 - b1.x) % 512, (ty * 8 - b1.y) % 512
        info.heartWord = w
      end
      w = 0
    end
    mapParts[#mapParts + 1] = string.char(w % 256, math.floor(w / 256))
  end
  check(hx ~= nil, "the used file's hearts")
  local fu2 = { vram = fu.vram:sub(1, sb) .. table.concat(mapParts) .. fu.vram:sub(sb + 0x801), pal = fu.pal, oam = fu.oam, io = fu.io }
  put("fileUsed", PPU.render(fu2, { skip = (find(fu, nameObj)) }), 240, 160)
  info.heartX, info.heartY = hx, hy
  -- the heart: BG1 tile 1 with the map word's palette
  local cb = math.floor(b1.cnt / 4) % 4 * 0x4000
  local hp = math.floor(info.heartWord / 4096)
  local hpx = {}
  for y = 0, 7 do
    for x = 0, 7 do
      local v = fu.vram:byte(cb + 32 + y * 4 + math.floor(x / 2) + 1) or 0
      local ci = (x % 2 == 1) and math.floor(v / 16) or v % 16
      if ci == 0 then hpx[#hpx + 1] = "\0\0\0\0" else
        local c = u16(fu.pal, (hp * 16 + ci) * 2)
        local R, G, B = c % 32, math.floor(c / 32) % 32, math.floor(c / 1024) % 32
        hpx[#hpx + 1] = string.char(R * 8 + math.floor(R / 4), G * 8 + math.floor(G / 4), B * 8 + math.floor(B / 4), 255)
      end
    end
  end
  put("heart", table.concat(hpx), 8, 8)
  local _, names = find(fu, nameObj)
  check(#names >= 1, "the used file's name")
  local nx, ny = 999, 0
  for _, ob in ipairs(names) do if ob.x < nx then nx, ny = ob.x, ob.y end end
  info.fileNameX, info.fileNameY = nx, ny
  local _, names2 = find(s.name, nameObj)
  nx, ny = 999, 0
  for _, ob in ipairs(names2) do if ob.x < nx then nx, ny = ob.x, ob.y end end
  info.nameX, info.nameY = nx, ny
  -- the Four Swords half: its title (A, then START skip its opening), the
  -- Multi-Pak screen's message box
  put("fsTitle", PPU.render(s.fsTitle), 240, 160)
  -- CHOOSE A GAME: both resting pictures and both shuffles, frame by frame
  check(r3.extra[F.PLAN3.rest[1]] and r3.extra[F.PLAN3.rest[2]], "the game screens")
  put("gsA", PPU.render(r3.extra[F.PLAN3.rest[1]]), 240, 160)
  put("gsF", PPU.render(r3.extra[F.PLAN3.rest[2]]), 240, 160)
  info.gsA2F, info.gsF2A = {}, {}
  for _, dir in ipairs({ { "a2f", F.PLAN3.a2f, info.gsA2F }, { "f2a", F.PLAN3.f2a, info.gsF2A } }) do
    for f = dir[2][1], dir[2][2] do
      check(r3.extra[f], "the shuffle frame %d", f)
      local name = "gs" .. dir[1] .. (f - dir[2][1])
      put(name, PPU.render(r3.extra[f]), 240, 160)
      dir[3][#dir[3] + 1] = name
    end
  end
  if tick then tick(3, 4) end
  local mpFrames = {}
  for f in pairs(r1.extra) do mpFrames[#mpFrames + 1] = f end
  table.sort(mpFrames)
  check(#mpFrames > 10, "the Multi-Pak screen")
  put("multipak", PPU.render(r1.extra[mpFrames[#mpFrames]]), 240, 160)
  local last
  for _, f in ipairs(mpFrames) do
    local box = PPU.render(r1.extra[f], { y0 = 112, y1 = 160 })
    if box ~= last then
      put("mp" .. f, box, 240, 48, 0, 112)
      info.multipak[#info.multipak + 1] = { f - mpFrames[1], "mp" .. f }
      last = box
    end
  end
  -- the boot: each frame's picture and fade (from the palettes the
  -- cartridge wrote, against the full-colour logo / title / file screens)
  local bases = { logo = r1.pals[60], title = r1.pals[200], file = r1.pals[F.PLAN.boot] }
  check(bases.logo and bases.title and bases.file, "the boot palettes")
  local order, at = { "logo", "title", "file" }, 1
  for f = 0, F.PLAN.boot do
    local p = r1.pals[f]
    local best
    -- the screens come in order: the one on show or a later one
    for i = at, 3 do
      local k = fadeOf(p, bases[order[i]])
      if not best or k[3] < best[4] then best = { order[i], k[1], k[2], k[3], i } end
    end
    at = best[5]
    info.boot[f + 1] = { best[1], best[2], math.floor(best[3] * 1000 + 0.5) / 1000 }
  end
  if tick then tick(4, 4) end
  info.size = size
  assert(cache:write(F.FILES.img, table.concat(blobs)))
  assert(cache:write(F.FILES.info, S.encode(info)))
  return info
end

function F.files() return { F.FILES.info, F.FILES.img } end

-- ---------------------------------------------------------------------------
-- the runtime
-- ---------------------------------------------------------------------------
-- the pictures (loaded once per game)
function F.load(game)
  if game._fe102 ~= nil then return game._fe102 or nil end
  game._fe102 = false
  local cache = game.opts and game.opts.cache
  if not (cache and cache.read and love and love.graphics) then return nil end
  local okI, src = pcall(cache.read, cache, F.FILES.info)
  local okB, blob = pcall(cache.read, cache, F.FILES.img)
  if not (okI and okB and type(src) == "string" and type(blob) == "string") then return nil end
  local info = require("src.zelda.alttp.Serialize").decode(src)
  if not info or #blob ~= info.size then return nil end
  local imgs = {}
  for name, e in pairs(info.images) do
    if name:match("^mp%d") or name:match("^gs") then
      imgs[name] = { lazy = e, x = e.x, y = e.y, w = e.w, h = e.h }   -- the message boxes: made when shown
    else
      imgs[name] = { image = PPU.image(blob:sub(e.off + 1, e.off + e.w * e.h * 4), e.w, e.h), x = e.x, y = e.y, w = e.w, h = e.h }
    end
  end
  -- the letter glyphs as quads of the two atlases
  local fe = { info = info, img = imgs, quads = {}, blob = blob }
  for p = 1, 2 do
    local a = imgs["glyphs" .. p]
    fe.quads[p] = {}
    for r = 0, 4 do
      for c = 0, 12 do
        fe.quads[p][r * 13 + c] = love.graphics.newQuad(c * 8, r * 16, 8, 16, a.w, a.h)
      end
    end
  end
  game._fe102 = fe
  return fe
end

function F.available(game) return F.load(game) ~= nil end

-- a picture by name (the lazy ones made when first shown)
function F.image(P, name)
  local b = P.img[name]
  if not b then return nil end
  if b.lazy then
    local e = b.lazy
    b.image, b.lazy = PPU.image(P.blob:sub(e.off + 1, e.off + e.w * e.h * 4), e.w, e.h), nil
  end
  return b.image
end

-- the front end's M4A player (the Four Swords half's engine: tmc/Audio.lua
-- plays M4A songs from an image + song table)
function F.audio(game)
  if game._fe102audio ~= nil then return game._fe102audio or nil end
  game._fe102audio = false
  local data, cache = game.data, game.opts and game.opts.cache
  if not (data and data.songs and cache and love and love.audio) or game.headless then return nil end
  local E = require("src.zelda.alttp.Extract")
  local songs = {}
  for _, s in ipairs(data.songs.songs or {}) do
    if s.tracks and s.voicegroup then
      local tr = {}
      for k, t in ipairs(s.tracks) do tr[k] = t + 0x08000000 end
      songs[s.index] = { tracks = tr, voicegroup = s.voicegroup + 0x08000000 }
    end
  end
  local store = { read = function(_, _) return cache:read(E.FILES.music) end }
  local o = game.opts.options or {}
  local vol = o.musicVol or 7
  if vol > 1 then vol = vol / 7 end
  local ok, au = pcall(require("src.zelda.tmc.Audio").new, store,
    { audio = { base = 0x08000000 + (data.songs.base or 0), songs = songs } }, { musicVol = vol, sfxVol = vol })
  game._fe102audio = ok and au or false
  return game._fe102audio or nil
end

function F.sfx(game, id)
  local au = F.audio(game)
  if au then pcall(au.playSfx, au, id) end
end

function F.bgm(game, id)
  local au = F.audio(game)
  if au then pcall(au.playBgm, au, id) end
end

function F.update(game)
  local au = game._fe102audio
  if au then pcall(au.update, au) end
end

function F.stopAudio(game)
  local au = game._fe102audio
  if au then pcall(au.quit, au) end
  game._fe102audio = nil
end

-- a name in the cartridge's letters at (x, y)
function F.drawName(fe, name, x, y)
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  for i, ch in ipairs(utf8chars(name)) do
    if i > F.NAME_MAX then break end
    local cell = CELL[ch]
    if cell then g.draw(fe.img["glyphs" .. cell[1]].image, fe.quads[cell[1]][cell[2] * 13 + cell[3]], x + 8 * (i - 1), y) end
  end
end

local function fadeRect(kind, a)
  if a <= 0 then return end
  local g = love.graphics
  if kind == "w" then g.setColor(1, 1, 1, a) else g.setColor(0, 0, 0, a) end
  g.rectangle("fill", 0, 0, 240, 160)
  g.setColor(1, 1, 1, 1)
end
F.fadeRect = fadeRect

-- the boot (frames 0 .. #boot - 1): true while it runs
function F.bootDraw(fe, t)
  local b = fe.info.boot[t + 1]
  if not b then return false end
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  local im = b[1] == "file" and fe.img.fileEmpty or fe.img[b[1]]
  g.draw(im.image, 0, 0)
  fadeRect(b[2], b[3])
  return true
end

-- the boot frame where the file screen's music starts (as the cartridge:
-- BGM 403 when task 8 begins)
function F.bootMusicFrame(fe)
  for i, b in ipairs(fe.info.boot) do if b[1] == "file" then return i - 1 end end
  return #fe.info.boot
end

-- ---------------------------------------------------------------------------
-- the screens (FrontEnd.lua hands its update / draw over when the pictures
-- are there; `fe` below is the FrontEnd object)
-- ---------------------------------------------------------------------------
F.SAVING_FRAMES = 90   -- OURS: END -> the dialog -> CHOOSE A FILE (the cartridge slides the panels back in ~180 frames)

-- the start of the boot (G.new: a game that starts at the power-on)
function F.bootFront(game)
  if game.state ~= "title" or game.opts.noFrontEnd or game.opts.skipTitle then return false end
  local FE = require("src.zelda.alttp.FrontEnd")
  if not (FE.available(game.data) and F.available(game)) then return false end
  game.frontFirst = true
  game.front = FE.new(game)
  game.state = "front"
  return true
end

local function pressed(input, b) return input and input.wasPressed(b) end

function F.feStart(fe)
  fe.p102 = F.load(fe.game)
  if not fe.p102 then return end
  fe.page, fe.btn = 1, 1
  if fe.game.frontFirst and not fe.game.bootDone then fe.screen = "boot"; fe.bootT = 0 end
end

local function toFile(fe)
  fe.screen = "file"
end

-- returns done (true when this module handled the frame), pick
function F.feUpdate(fe, input)
  local game, P = fe.game, fe.p102
  F.update(game)
  local sc = fe.screen
  if sc == "boot" then
    fe.bootT = fe.bootT + 1
    if fe.bootT == F.bootMusicFrame(P) then F.bgm(game, F.BGM.files) end
    if fe.bootT >= #P.info.boot then game.bootDone = true; toFile(fe) end
  elseif sc == "file" then
    if pressed(input, "a") or pressed(input, "start") then
      if fe.used then
        F.sfx(game, F.SFX.letter); F.bgm(game, F.BGM.game)
        fe.screen = "game"
      else
        F.sfx(game, F.SFX.open)
        fe.screen, fe.row, fe.col, fe.page, fe.btn, fe.name = "name", 0, 0, 1, 1, ""
      end
    end
  elseif sc == "name" then
    local moved = false
    if pressed(input, "up") or pressed(input, "down") then
      local d = pressed(input, "up") and -1 or 1
      local r = (fe.row + d) % 6
      if r == 5 then fe.btn = F.BUTTON_COLS[fe.col] elseif fe.row == 5 then fe.col = F.BUTTON_UP[fe.btn] end
      fe.row, moved = r, true
    end
    if pressed(input, "left") or pressed(input, "right") then
      local d = pressed(input, "left") and -1 or 1
      if fe.row == 5 then fe.btn = (fe.btn - 1 + d) % 4 + 1 else fe.col = (fe.col + d) % 13 end
      moved = true
    end
    if moved then F.sfx(game, F.SFX.cursor) end
    local chars = utf8chars(fe.name)
    if pressed(input, "b") then
      if #chars > 0 then table.remove(chars); fe.name = table.concat(chars) end
      F.sfx(game, F.SFX.delete)
    elseif pressed(input, "start") then
      fe.row, fe.btn = 5, 4
      F.sfx(game, F.SFX.open)
    elseif pressed(input, "a") then
      if fe.row < 5 then
        local ch = F.charAt(fe.page, fe.row, fe.col)
        if ch then
          if #chars >= F.NAME_MAX then chars[F.NAME_MAX] = ch else chars[#chars + 1] = ch end
          fe.name = table.concat(chars)
        end
        F.sfx(game, F.SFX.letter)
      elseif fe.btn == 1 or fe.btn == 2 then
        fe.page = fe.btn
        F.sfx(game, F.SFX.letter)
      elseif fe.btn == 3 then
        if #chars > 0 then table.remove(chars); fe.name = table.concat(chars) end
        F.sfx(game, F.SFX.delete)
      else
        F.sfx(game, F.SFX.letter)
        if #chars > 0 then
          fe.chosenName = fe.name
          fe.screen, fe.savingT = "saving", 0
        else
          toFile(fe)   -- no name: back to CHOOSE A FILE, the file stays empty
        end
      end
    end
  elseif sc == "saving" then
    fe.savingT = fe.savingT + 1
    if fe.savingT >= F.SAVING_FRAMES then fe.used = true; toFile(fe) end
  elseif sc == "game" then
    if fe.gsAnim then
      -- the shuffle runs; keys are ignored until it ends (as the cartridge)
      fe.gsAnim.t = fe.gsAnim.t + 1
      if fe.gsAnim.t >= #fe.gsAnim.list then fe.choice, fe.gsAnim = fe.gsAnim.to, nil end
      return true, nil
    end
    if pressed(input, "up") or pressed(input, "down") or pressed(input, "left") or pressed(input, "right") then
      F.sfx(game, F.SFX.cursor)
      local list = P.info and (fe.choice == 1 and P.info.gsA2F or P.info.gsF2A)
      if list and #list > 0 then fe.gsAnim = { t = 0, list = list, to = 3 - fe.choice }
      else fe.choice = 3 - fe.choice end
      return true, nil
    end
    if pressed(input, "b") then F.sfx(game, F.SFX.delete); F.bgm(game, F.BGM.files); toFile(fe)
    elseif pressed(input, "a") or pressed(input, "start") then
      F.sfx(game, F.SFX.letter)
      if fe.choice == 1 then return true, "alttp" end
      fe.screen, fe.mpT, fe.mpShown = "multipak", 0, nil
    end
  elseif sc == "multipak" then
    fe.mpT = fe.mpT + 1
    local list = P.info.multipak
    local last = list[#list][1]
    local shown
    for _, e in ipairs(list) do if e[1] <= fe.mpT then shown = e[2] end end
    if shown ~= fe.mpShown then
      fe.mpShown = shown
      if fe.mpT - (fe.mpSfxT or -99) >= 6 then fe.mpSfxT = fe.mpT; F.sfx(game, F.SFX.type) end
    end
    if fe.mpT > last then
      if pressed(input, "a") then fe.screen = "fstitle"; F.bgm(game, F.BGM.fsTitle)
      elseif pressed(input, "b") then fe.screen = "game"; F.bgm(game, F.BGM.game) end   -- OURS: back (the cartridge: power off)
    end
  elseif sc == "fstitle" then
    if pressed(input, "start") or pressed(input, "a") then F.sfx(game, F.SFX.letter); return true, "fs" end
    if pressed(input, "b") then fe.screen = "game"; F.bgm(game, F.BGM.game) end   -- OURS
  end
  return true, nil
end

local function drawFile(fe)
  local P = fe.p102
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  if fe.used then
    g.draw(P.img.fileUsed.image, 0, 0)
    F.drawName(P, fe:playerName() or "", P.info.fileNameX, P.info.fileNameY)
    local st = fe.game.stats or {}
    local n = math.max(1, math.min(20, math.floor((st.healthMax or 24) / 8)))
    for i = 0, n - 1 do
      g.draw(P.img.heart.image, P.info.heartX + 8 * (i % 10), P.info.heartY + 8 * math.floor(i / 10))
    end
  else
    g.draw(P.img.fileEmpty.image, 0, 0)
  end
end

-- true when drawn here
function F.feDraw(fe)
  local P = fe.p102
  local g = love.graphics
  local sc = fe.screen
  g.setColor(1, 1, 1, 1)
  if sc == "boot" then
    local b = P.info.boot[math.min(#P.info.boot, fe.bootT + 1)]
    if b[1] == "file" then drawFile(fe) else g.draw(P.img[b[1]].image, 0, 0) end
    fadeRect(b[2], b[3])
  elseif sc == "file" then
    drawFile(fe)
  elseif sc == "name" then
    g.draw(P.img[fe.page == 2 and "nameSmall" or "name"].image, 0, 0)
    if fe.row == 5 then
      local b = P.img["button" .. fe.btn]
      g.draw(b.image, b.x, b.y)
    else
      g.draw(P.img.cursor.image, 16 + 16 * fe.col, 45 + 16 * fe.row)
    end
    local n = #utf8chars(fe.name)
    F.drawName(P, fe.name, P.info.nameX, P.info.nameY)
    local c = P.img.caret
    g.draw(c.image, c.x + 8 * math.min(n, F.NAME_MAX - 1), c.y)
  elseif sc == "saving" then
    g.draw(P.img.saving.image, 0, 0)
    F.drawName(P, fe.chosenName or "", P.info.nameX, P.info.nameY)
  elseif sc == "game" then
    -- round 102b: the cartridge's pictures (no more compose: its two cards
    -- were drawn at A Link to the Past's places whatever the choice)
    local name
    if fe.gsAnim then name = fe.gsAnim.list[math.min(#fe.gsAnim.list, fe.gsAnim.t + 1)]
    else name = (fe.choice == 2) and "gsF" or "gsA" end
    local im = F.image(P, name)
    if not im then return false end
    g.draw(im, 0, 0)
  elseif sc == "multipak" then
    g.draw(P.img.multipak.image, 0, 0)
    if fe.mpShown then
      local b = P.img[fe.mpShown]
      if b.lazy then
        local e = b.lazy
        b.image, b.lazy = PPU.image(P.blob:sub(e.off + 1, e.off + e.w * e.h * 4), e.w, e.h), nil
      end
      g.draw(b.image, 0, b.y)
    end
  elseif sc == "fstitle" then
    g.draw(P.img.fsTitle.image, 0, 0)
  end
  return true
end

return F
