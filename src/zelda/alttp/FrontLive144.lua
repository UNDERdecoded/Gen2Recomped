-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 144: THE FRONT END RUN BY THE CARTRIDGE'S OWN CODE, LIVE.
--
-- Round 102 kept pictures of the front end from an import-time run of the
-- cartridge (FrontRun's Thumb interpreter) and drew the screens with the
-- port's own rules: no panel slides, one file, COPY / ERASE / OPTIONS shown
-- but dead, the Four Swords title without its sword. The interpreter turned
-- out to be cheap (well under a millisecond a frame on the front end), so
-- now the cartridge's front end itself runs while the player is in it: the
-- logos, the title, CHOOSE A FILE with its panel slides and cursor, the
-- three files, ENTER A NAME (both pages, the buttons, the saving box), COPY
-- (the source, the destination, the copying box), ERASE (the file, the
-- confirm, the erasing box), CHOOSE A GAME's shuffle, the Multi-Pak screen and the Four Swords title with its
-- sword slide -- every picture, animation, timing and sound is the
-- cartridge's own.
--
-- What it needs from the import: the ROM pages the front end touches. The
-- import runs the front end through a key script that walks every screen
-- (a private copy of FrontRun whose string.byte records the ROM pages it
-- reads), widens each page to its 4 KB block, and keeps those blocks in the
-- player's cache (front144.bin; nothing of it ships). At run time the
-- interpreter gets an 8 MB string of those blocks; a block that was never
-- read holds 0xDE00 (an undefined Thumb op), so a path the script missed
-- stops the run and the round-102 screens take over (`M.fail`).
--
-- The cartridge's saves (traced, round 144):
--   * the EEPROM is used through 0x08067BBC (save an entry: the table entry
--     0x08068014(idx) -> {size, checksum blocks, data blocks}; checksum =
--     0x080679B0("S4FT", 4) + 0x080679B0(data, size), stored with its
--     negation) and 0x08067CBC (load an entry);
--   * entries 0-2 are A Link to the Past's file data (0x480 bytes, the WRAM
--     image at 0x02002000), saved by 0x080679F0(file, ptr); entries 4-6 are
--     the shared file records (64 bytes at 0x0200B250 + 0x40 * file: +8 the
--     name in cp1252, 6 letters; +4..+7 the Four Swords counters), saved by
--     0x08067A18(file, ptr);
--   * at boot (0x08011344 per file) the record and the data are loaded; the
--     file screen's summary (0x08068260 -> 0x0202A6F0 + 16 * file) takes
--     the deaths' total (+0x3EC), the health (+0x34D) and its capacity
--     (+0x34C, at most 0xA0), the sword / shield / mail (+0x33D / +0x33E /
--     +0x33F), the Hurricane Spin byte (+0x3F0) and the net (+0x32F);
--   * COPY = 0x08011228(src, dst), ERASE = 0x080112B8(file); the file chosen
--     for A Link to the Past is +4 of IWRAM (0x03000004) when the front end
--     hands over (task 0x03006D10 = 13); the Four Swords half is task 9.
--
-- The port's files: the cartridge's three files are the version's first
-- three save slots (the launcher's list, made when first written). At the
-- front end's start the interpreter's EEPROM gets, for each slot with a
-- save, a record (the cartridge's fresh-file record from the import with the
-- save's name) and the data's summary fields, written by the cartridge's own
-- save routines (so its checksums are its own). The cartridge's own actions
-- then reach the slots: a named file -> a save holding the name (a new game),
-- COPY -> the slot's save copied, ERASE -> the slot deleted (moved to the
-- launcher's deleted/ folder, restorable) and an empty one put at its place.
-- Choosing a file for A Link to the Past makes that slot the active one; a
-- slot other than the running game's starts a new game object on its save
-- (as Start143's quit does), straight to the castle title.
--
-- OURS: the Four Swords half stops at its title's START (the port's Four
-- Swords then, as round 102); OPTIONS / the Four Swords counters are the
-- cartridge's but the port keeps no Four Swords record (a fresh one each
-- start); without a host (tests, harness) file 1 is the game's own save.

local bit = require("bit")
local band, bor, bxor = bit.band, bit.bor, bit.bxor

local M = { NAME = "frontlive144" }

M.FILES = { info = "data/generated/alttp_front144.lua", pages = "assets/generated/alttp/front144.bin" }
M.PAGE, M.BLOCK = 256, 4096

-- cartridge addresses (logic, not data)
M.A = {
  songStart = 0x08134708, task = 0x03006D10, fileIdx = 0x03000004,
  recSave = 0x08067A18, dataSave = 0x080679F0, copy = 0x08011228, erase = 0x080112B8,
  entry = 0x08067BBC, sum = 0x080679B0, scratch = 0x0203F000,
}
M.TASK = { alttp = 13, fs = 9 }
M.SONG_FS_TITLE = 434      -- the Four Swords title's song: its START is the port's Four Swords
M.KEYS = { a = 1, b = 2, select = 4, start = 8, right = 16, left = 32, up = 64, down = 128, r = 256, l = 512 }
-- the summary's fields in the 0x480-byte data (0x08068260's offsets)
M.DATA = { size = 0x480, deaths = 0x3EC, health = 0x34D, healthMax = 0x34C, sword = 0x33D, shield = 0x33E,
           mail = 0x33F, riddle = 0x3F0, net = 0x32F }
M.REC = { size = 0x40, name = 8, nameLen = 6 }

M.disabled = false

-- ---------------------------------------------------------------------------
-- a private FrontRun (its own module table: the overrides below never touch
-- the shared one the other import stages use); byteFn records ROM reads
-- ---------------------------------------------------------------------------
local function frontRunSource()
  if love and love.filesystem and love.filesystem.read then
    local ok, src = pcall(love.filesystem.read, "src/zelda/alttp/FrontRun.lua")
    if ok and type(src) == "string" then return src end
  end
  local path = package.searchpath and package.searchpath("src.zelda.alttp.FrontRun", package.path)
  if path then
    local f = io.open(path, "rb")
    if f then local s = f:read("*a"); f:close(); return s end
  end
  return nil
end

function M.privateRun(byteFn)
  local src = frontRunSource()
  if not src then return nil, "no FrontRun source" end
  local chunk, err = loadstring(src, "=FrontRun144")
  if not chunk then return nil, err end
  local strT = setmetatable({ byte = byteFn or string.byte }, { __index = string })
  setfenv(chunk, setmetatable({ string = strT }, { __index = _G }))
  local ok, FRi = pcall(chunk)
  if not ok or type(FRi) ~= "table" then return nil, tostring(FRi) end
  return FRi
end

-- ---------------------------------------------------------------------------
-- names: the cartridge's letters are cp1252 (A = 0x41, À = 0xC0, Œ = 0x8C)
-- ---------------------------------------------------------------------------
local CP = { [0x152] = 0x8C, [0x153] = 0x9C }
local UNCP = { [0x8C] = "Œ", [0x9C] = "œ" }
local function utf8chars(s)
  local t = {}
  for ch in tostring(s or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do t[#t + 1] = ch end
  return t
end
local function codepoint(ch)
  local b1, b2, b3 = ch:byte(1, 3)
  if b1 < 0x80 then return b1 end
  if b1 < 0xE0 then return (b1 - 0xC0) * 64 + (b2 - 0x80) end
  return ((b1 - 0xE0) * 64 + (b2 - 0x80)) * 64 + (b3 - 0x80)
end
function M.encodeName(name)
  local out = {}
  for _, ch in ipairs(utf8chars(name)) do
    if #out >= M.REC.nameLen then break end
    local c = codepoint(ch)
    c = CP[c] or c
    if c >= 0x20 and c < 0x100 then out[#out + 1] = c else out[#out + 1] = 0x3F end
  end
  return out
end
function M.decodeName(bytes)
  local out = {}
  for _, c in ipairs(bytes) do
    if c == 0 then break end
    if UNCP[c] then out[#out + 1] = UNCP[c]
    elseif c < 0x80 then out[#out + 1] = string.char(c)
    else out[#out + 1] = string.char(0xC0 + math.floor(c / 64), 0x80 + c % 64) end
  end
  return table.concat(out)
end

-- a port save -> the data fields the file screen's summary reads
function M.dataFields(save)
  local sv = type(save) == "table" and save.alttp
  if type(sv) ~= "table" then return nil end
  local st = type(sv.stats) == "table" and sv.stats or {}
  local p = type(sv.progress) == "table" and sv.progress or {}
  local inv = type(p.inv) == "table" and p.inv or {}
  local function iv(a) return tonumber(inv[a] or inv[tostring(a)]) or 0 end
  local D = M.DATA
  local f = {}
  local hm = math.max(8, math.min(0xA0, math.floor(tonumber(st.healthMax) or 0x18)))
  f[D.healthMax] = hm
  f[D.health] = math.max(0, math.min(hm, math.floor(tonumber(st.health) or hm)))
  f[D.sword] = iv(0x3D) > 0 and iv(0x3D) or ((p.sword and (tonumber(p.swordLevel) or 1)) or 0)
  f[D.shield] = iv(0x3E) > 0 and iv(0x3E) or (tonumber(p.shieldLevel) or 0)
  f[D.mail] = iv(0x3F)
  f[D.net] = iv(0x2F)
  f[D.riddle] = (p.riddleFlag == true or p.riddleFlag == 1) and 1 or 0
  local d = type(p.deaths109) == "table" and p.deaths109 or nil
  local total = d and tonumber(d[16]) or 0xFFFF
  f[D.deaths] = band(total, 0xFF); f[D.deaths + 1] = band(math.floor(total / 256), 0xFF)
  for k, v in pairs(f) do f[k] = band(math.floor(v), 0xFF) end
  return f
end

-- ---------------------------------------------------------------------------
-- the machine
-- ---------------------------------------------------------------------------
-- a live run: opts = { rom = 8 MB string, files = { [1..3] = { name = bytes, data = fields } | nil },
--   template = record bytes (64), songs = { [id] = player }, onSong(id, bgm), onEvent(kind, a, b),
--   byteFn (recording) }
function M.newMachine(opts)
  local FRi, err = M.privateRun(opts.byteFn)
  if not FRi then return nil, err end
  local A = M.A
  local lv = { keys = 0, frame = -1, S = nil, events = {}, opts = opts, FR = FRi }
  local eep = {}
  lv.eep = eep
  local injecting = false
  local copyFrame = -99
  local new0 = FRi.new
  FRi.new = function(rom)
    local S = new0(rom)
    lv.S = S
    local r = S.r
    -- the EEPROM: our table (FrontRun.boot puts its own hooks after new())
    local myRead = function()
      local blk, dst = r[0] % 65536, r[1]
      local e = eep[blk]
      for i = 0, 7 do S.w8(dst + i, e and e[i] or 0xFF) end
      r[0] = 0; r[15] = r[14] - r[14] % 2
      return true
    end
    local myWrite = function()
      local blk, src = r[0] % 65536, r[1]
      local e = {}
      for i = 0, 7 do e[i] = S.r8(src + i) end
      eep[blk] = e
      r[0] = 0; r[15] = r[14] - r[14] % 2
      return true
    end
    local hooks = {}
    hooks[FRi.A.eepRead], hooks[FRi.A.eepWrite] = myRead, myWrite
    setmetatable(S.hooks, { __newindex = function(t, k, v) rawset(t, k, hooks[k] or v) end })
    -- the songs the cartridge starts
    rawset(S.hooks, A.songStart, function()
      local id = r[0] % 65536
      lv.songs = (lv.songs or 0) + 1
      if id == M.SONG_FS_TITLE then lv.fsTitle = true end
      if opts.onSong then opts.onSong(id) end
      return false
    end)
    -- the file actions
    local function ev(kind, a, b, c)
      if injecting then return end
      lv.events[#lv.events + 1] = { kind, a, b, lv.frame }
      if opts.onEvent then opts.onEvent(kind, a, b, lv, c) end
    end
    rawset(S.hooks, A.copy, function()
      copyFrame = lv.frame
      ev("copy", band(r[0], 7) + 1, band(r[1], 7) + 1)
      return false
    end)
    rawset(S.hooks, A.erase, function() ev("erase", band(r[0], 7) + 1); return false end)
    rawset(S.hooks, A.recSave, function()
      if lv.frame ~= copyFrame then
        local name, recb = {}, {}
        for i = 0, M.REC.nameLen - 1 do name[#name + 1] = S.r8(r[1] + M.REC.name + i) end
        for i = 0, M.REC.size - 1 do recb[i + 1] = S.r8(r[1] + i) end
        recb[M.REC.size] = 0
        ev("name", band(r[0], 7) + 1, M.decodeName(name), recb)
      end
      return false
    end)
    return S
  end
  local function inject(S)
    injecting = true
    for k = 1, 3 do
      local f = opts.files and opts.files[k]
      if f then
        local base = A.scratch
        for i = 0, M.DATA.size - 1 do S.w8(base + i, 0) end
        if f.data then
          for o, v in pairs(f.data) do S.w8(base + o, v) end
          S.ncall(A.dataSave, k - 1, base)
        end
        local tp = f.record or opts.template or {}
        for i = 0, M.REC.size - 1 do S.w8(base + i, tp[i + 1] or 0) end
        local nb = f.name or {}
        for i = 0, M.REC.nameLen - 1 do S.w8(base + M.REC.name + i, nb[i + 1] or 0) end
        S.ncall(A.recSave, k - 1, base)
      end
    end
    injecting = false
  end
  FRi.oamRows = function(S)
    lv.frame = lv.frame + 1
    if lv.frame == 0 and opts.files then inject(S) end
    coroutine.yield()
    return {}
  end
  FRi.ioRegs = function() return {} end
  local plan = {
    keys = setmetatable({}, { __index = function() return lv.keys end }),
    shots = setmetatable({}, { __index = function() return "live" end }),
    last = 2 ^ 40,
  }
  lv.co = coroutine.create(function() return FRi.boot(opts.rom, plan) end)
  return lv
end

-- one frame with these keys; errors when the run stops
function M.step(lv, mask)
  lv.prevKeys = lv.keys
  lv.keys = mask or 0
  local ok, err = coroutine.resume(lv.co)
  if not ok then error("front144: " .. tostring(err), 0) end
  if coroutine.status(lv.co) == "dead" then error("front144: the front end stopped", 0) end
  return lv
end

function M.task(lv) return lv.S and lv.S.r8(M.A.task) or nil end

-- what the cartridge hands over now: "alttp", file | "fs" | nil
function M.handover(lv)
  local t = M.task(lv)
  if t == M.TASK.alttp then return "alttp", lv.S.r8(M.A.fileIdx) + 1 end
  if t == M.TASK.fs and lv.fsTitle and band(lv.keys, 8) ~= 0 and band(lv.prevKeys or 0, 8) == 0 then return "fs" end
  return nil
end

-- ---------------------------------------------------------------------------
-- the import: run the script with the ROM reads recorded, keep the blocks
-- ---------------------------------------------------------------------------
-- the script (GBA key masks by frame): one used file (injected as the port
-- would), a second file named on both letter pages with the buttons, COPY to
-- file 3 and back out, ERASE file 3 with its confirm, a QUIT, CHOOSE A GAME
-- both ways, the Multi-Pak screen, the Four Swords title (sword slide,
-- START, the link wait); a second run picks A Link to the Past.
M.SCRIPT = {
  -- file 1 injected and shown at ~420; DOWN -> file 2, A -> ENTER A NAME
  { 430, 128 }, { 460, 1 },
  -- letters: A, RIGHT A, DOWN x2 (row 2) A, DOWN x3 -> buttons (abc), A (abc page), UP A, LEFT x2 to <-, ...
  { 520, 1 }, { 532, 16 }, { 544, 1 }, { 556, 128 }, { 568, 128 }, { 580, 1 },
  { 592, 128 }, { 604, 128 }, { 616, 128 }, { 628, 1 }, { 640, 64 }, { 652, 1 }, { 664, 2 },
  { 676, 128 }, { 688, 16 }, { 700, 1 }, { 712, 32 }, { 724, 32 }, { 736, 1 }, { 748, 64 }, { 760, 1 },
  { 772, 16 }, { 784, 1 }, { 796, 8 }, { 820, 1 },
  -- saved; back on CHOOSE A FILE ~1050: DOWN to file 3, DOWN COPY, A (the source: UP UP = file 1), A,
  -- (to which file?) DOWN.. A, confirm LEFT A
  { 1100, 128 }, { 1130, 128 }, { 1160, 1 }, { 1240, 64 }, { 1260, 64 }, { 1290, 1 },
  { 1380, 64 }, { 1420, 1 }, { 1500, 32 }, { 1520, 1 },
  -- ERASE: RIGHT from COPY, A, UP to file 3, A, LEFT, A
  { 1800, 128 }, { 1820, 16 }, { 1840, 1 }, { 1920, 64 }, { 1950, 1 }, { 2030, 32 }, { 2050, 1 },
  -- COPY then QUIT; ERASE then B
  { 2300, 128 }, { 2320, 1 }, { 2400, 1 }, { 2480, 16 }, { 2500, 1 }, { 2580, 2 },
  -- to file 1, A -> the sword beam message, A -> CHOOSE A GAME, the shuffle both ways, Four Swords, A (Multi-Pak)
  { 2660, 64 }, { 2690, 64 }, { 2720, 64 }, { 2780, 1 }, { 3050, 1 },
  { 3320, 128 }, { 3360, 64 }, { 3400, 128 }, { 3440, 1 }, { 4140, 1 }, { 4500, 8 }, { 4720, 8 },
  last = 5000,
}
M.SCRIPT2 = { { 430, 1 }, { 700, 1 }, { 950, 1 }, last = 1200 }   -- file 1 -> CHOOSE A GAME -> A Link to the Past

local function scriptKeys(sc)
  local k = {}
  for _, e in ipairs(sc) do k[e[1]] = e[2] end
  return k
end

-- run a script on a machine; frames -> keys held for 4 frames from each entry
function M.runScript(opts, sc, onFrame)
  local lv, err = M.newMachine(opts)
  if not lv then error("front144: " .. tostring(err), 0) end
  local keys = scriptKeys(sc)
  local held, left = 0, 0
  for f = 0, sc.last do
    if keys[f] then held, left = keys[f], 4 end
    M.step(lv, left > 0 and held or 0)
    left = left - 1
    if onFrame and onFrame(lv, f) then break end   -- the handover: the script stops there
  end
  return lv
end

-- the import's made-up file 1 (the summary branch of a used file)
M.COVER_FILE = { name = { 0x41, 0x42 }, data = { [0x34C] = 0x28, [0x34D] = 0x20, [0x33D] = 2, [0x33E] = 2, [0x33F] = 1, [0x3EC] = 3, [0x3ED] = 0 } }

-- the fresh-file record: a blank run naming file 1 (A, START, END), its 64 bytes at the save (name and
-- the load's status byte cleared)
function M.freshTemplate(rom, byteFn)
  local template
  local blank = { { 424, 1 }, { 500, 1 }, { 520, 8 }, { 540, 1 }, last = 700 }
  M.runScript({ rom = rom, byteFn = byteFn, onEvent = function(kind, a, b, lv)
    if kind == "name" and not template then
      template = {}
      local base = 0x0200B250 + (a - 1) * 0x40
      for i = 0, M.REC.size - 1 do template[i + 1] = lv.S.r8(base + i) end
    end
  end }, blank)
  if not template then error("ALttP import (front end, round 144): no fresh-file record", 0) end
  for i = 0, M.REC.nameLen - 1 do template[M.REC.name + 1 + i] = 0 end
  template[M.REC.size] = 0   -- +0x3F: the load's status byte
  return template
end

function M.importPages(romData, cache, tick)
  local S = require("src.zelda.alttp.Serialize")
  local rom = romData
  local pages = {}
  local sbyte = string.byte
  local floor = math.floor
  local rshift = bit.rshift
  -- an array (page + 1 -> true / false): its stores stay cheap over the ~70 million reads
  local seen = {}
  for p = 1, math.ceil(#rom / 256) + 1 do seen[p] = false end
  local rec = function(s, i, j)
    if s == rom then
      -- reads are 1, 2 or 4 bytes inside one page (aligned), or a short string run
      seen[rshift(i - 1, 8) + 1] = true
      if j and j > i then seen[rshift(j - 1, 8) + 1] = true end
    end
    return sbyte(s, i, j)
  end
  local template = M.freshTemplate(rom, rec)
  if tick then tick(1, 3) end
  local files = { M.COVER_FILE }
  local evs = {}
  local lv1 = M.runScript({ rom = rom, byteFn = rec, files = files, template = template,
                            onEvent = function(kind, a, b) evs[#evs + 1] = kind end }, M.SCRIPT)
  if tick then tick(2, 3) end
  local lv2 = M.runScript({ rom = rom, byteFn = rec, files = files, template = template }, M.SCRIPT2,
    function(lv) if M.handover(lv) == "alttp" then lv.handed = lv.frame; return true end end)
  if not lv2.handed then error("ALttP import (front end, round 144): the script did not reach A Link to the Past", 0) end
  -- the 4 KB blocks of every page read
  local per = M.BLOCK / M.PAGE
  local blocks = {}
  for p, v in ipairs(seen) do if v then pages[p - 1] = true end end
  for p in pairs(pages) do blocks[floor(p / per)] = true end
  local list = {}
  for b in pairs(blocks) do list[#list + 1] = b end
  table.sort(list)
  local parts, runs = {}, {}
  for _, b in ipairs(list) do
    parts[#parts + 1] = rom:sub(b * M.BLOCK + 1, (b + 1) * M.BLOCK)
    local last = runs[#runs]
    if last and last[1] + last[2] == b then last[2] = last[2] + 1 else runs[#runs + 1] = { b, 1 } end
  end
  local blob = table.concat(parts)
  local info = { runs = runs, size = #blob, romSize = #rom, template = template, events = evs,
                 handedAt = lv2.handed, frames = M.SCRIPT.last }
  assert(cache:write(M.FILES.pages, blob))
  assert(cache:write(M.FILES.info, S.encode(info)))
  if tick then tick(3, 3) end
  return info
end

function M.files() return { M.FILES.info, M.FILES.pages } end

-- ---------------------------------------------------------------------------
-- the runtime
-- ---------------------------------------------------------------------------
local FILL = ("\0\222"):rep(M.BLOCK / 2)

-- the import's blocks -> the interpreter's ROM string (once per process)
local romCache = setmetatable({}, { __mode = "k" })
function M.loadRom(cache)
  if not (cache and cache.read) then return nil end
  if romCache[cache] then return romCache[cache].rom, romCache[cache].info end
  local okI, src = pcall(cache.read, cache, M.FILES.info)
  local okB, blob = pcall(cache.read, cache, M.FILES.pages)
  if not (okI and okB and type(src) == "string" and type(blob) == "string") then return nil end
  local info = require("src.zelda.alttp.Serialize").decode(src)
  if type(info) ~= "table" or info.size ~= #blob or type(info.runs) ~= "table" then return nil end
  local nblocks = math.ceil((info.romSize or 0) / M.BLOCK)
  local have = {}
  local at = 0
  for _, r in ipairs(info.runs) do
    for b = r[1], r[1] + r[2] - 1 do have[b] = at; at = at + M.BLOCK end
  end
  local parts = {}
  for b = 0, nblocks - 1 do
    local o = have[b]
    parts[#parts + 1] = o and blob:sub(o + 1, o + M.BLOCK) or FILL
  end
  local rom = table.concat(parts)
  romCache[cache] = { rom = rom, info = info }
  return rom, info
end

-- the port's three files (the version's first three slots) or, without a
-- host, the game's own save as file 1
function M.slots(game)
  local out = { ids = {}, saves = {}, host = nil }
  local h = game.opts and game.opts.host
  if h and h.version and not (h.extra and h.extra.noSaves) then
    local okD, SaveData = pcall(require, "src.core.SaveData")
    local okS, Saves = pcall(require, "src.zelda.ZeldaSaves")
    if okD and okS then
      out.host, out.SaveData, out.Saves = h, SaveData, Saves
      local rows = SaveData.listSlots(h.version) or {}
      for k = 1, 3 do
        local row = rows[k]
        if row then
          out.ids[k] = row.id
          if row.exists then
            local ok, sv = pcall(Saves.load, h.version, row.id)
            if ok and type(sv) == "table" then out.saves[k] = sv end
          end
        end
      end
      return out
    end
  end
  if type(game.opts.save) == "table" then out.saves[1] = game.opts.save end
  return out
end

local function fileFor(save)
  if type(save) ~= "table" then return nil end
  local name = type(save.name) == "string" and save.name or nil
  if not name or name == "" then return nil end
  local rec = type(save.front144Rec) == "table" and #save.front144Rec == M.REC.size and save.front144Rec or nil
  return { name = M.encodeName(name), data = M.dataFields(save), record = rec }
end

-- the slot of file k, made when missing
local function slotId(sl, k)
  if sl.ids[k] then return sl.ids[k] end
  local v = sl.host.version
  local rows = sl.SaveData.listSlots(v) or {}
  while #rows < k do
    if not sl.SaveData.createSlot(v) then return nil end
    rows = sl.SaveData.listSlots(v) or {}
  end
  for i = 1, 3 do sl.ids[i] = rows[i] and rows[i].id or nil end
  return sl.ids[k]
end

-- the cartridge's actions -> the slots
function M.apply(game, sl, kind, a, b, rec)
  game.front144Events = game.front144Events or {}
  local e = { kind, a, b }
  game.front144Events[#game.front144Events + 1] = e
  -- a record saved for a used file (the Four Swords half's flags): kept with the save, never a new file
  if kind == "name" and sl.saves[a] then
    e[1] = "record"
    local sv = sl.saves[a]
    sv.front144Rec = rec
    local cur = (not sl.host and a == 1) or (sl.host and sl.ids[a] == sl.host.slot)
    if cur then game.front144Rec = rec end
    if sl.host and sl.ids[a] then e.ok = sl.Saves.write(sl.host.version, sl.ids[a], sv) end
    return
  end
  if not sl.host then
    if kind == "name" then sl.saves[a] = { name = b } end
    if kind == "copy" then sl.saves[b] = sl.saves[a] end
    if kind == "erase" then sl.saves[a] = nil end
    return
  end
  local v, SD, Saves = sl.host.version, sl.SaveData, sl.Saves
  if kind == "name" then
    local id = slotId(sl, a)
    if id then
      local sv = { name = b }
      local ok = Saves.write(v, id, sv)
      if ok then sl.saves[a] = sv end
      e.ok = ok
    end
  elseif kind == "copy" then
    local src, dst = sl.saves[a], slotId(sl, b)
    if src and dst then
      local copy = require("src.zelda.alttp.Serialize").decode(require("src.zelda.alttp.Serialize").encode(src))
      local ok = Saves.write(v, dst, copy)
      if ok then sl.saves[b] = copy end
      e.ok = ok
    end
  elseif kind == "erase" then
    local id = sl.ids[a]
    if id then
      local ok = SD.deleteSlot(v, id)
      local nid = ok and SD.createSlot(v)
      if nid then
        -- the empty slot takes the erased one's place in the list
        local opts = SD.loadOptions(nil)
        local reg = opts.saveSlots and opts.saveSlots[v]
        if reg and reg.list then
          for i, x in ipairs(reg.list) do if x == nid then table.remove(reg.list, i) break end end
          table.insert(reg.list, math.min(a, #reg.list + 1), nid)
          SD.saveOptions(opts, nil)
        end
        if sl.host.slot == id then sl.host.slot = nid; if sl.host.gameOpts then sl.host.gameOpts.save = nil end end
        sl.ids[a] = nid
      end
      sl.saves[a] = nil
      e.ok = ok and true or false
    end
  end
end

-- start the live front end for a FrontEnd object (nil when unavailable)
function M.start(fe)
  if M.disabled then return nil end
  local game = fe.game
  local cache = game.opts and game.opts.cache
  local rom, info = M.loadRom(cache)
  if not rom then return nil end
  local songs = {}
  for _, s in ipairs(game.data and game.data.songs and game.data.songs.songs or {}) do
    if s.index then songs[s.index] = s.player end
  end
  local F = require("src.zelda.alttp.Front102")
  local sl = M.slots(game)
  local files = {}
  for k = 1, 3 do files[k] = fileFor(sl.saves[k]) end
  local lv, err = M.newMachine({
    rom = rom, files = files, template = info.template,
    onSong = function(id)
      game.front144Songs = (game.front144Songs or 0) + 1
      game.front144LastSong = id
      if songs[id] == 0 then F.bgm(game, id) else F.sfx(game, id) end
    end,
    onEvent = function(kind, a, b, _, rec) M.apply(game, sl, kind, a, b, rec) end,
  })
  if not lv then return nil, err end
  lv.slots = sl
  return lv
end

local function inputMask(input)
  if not (input and input.isDown) then return 0 end
  local m = 0
  for b, v in pairs(M.KEYS) do
    local ok, d = pcall(input.isDown, b)
    if ok and d then m = m + v end
  end
  return m
end
M.inputMask = inputMask

-- the picture of the frame
local function render(lv)
  if not (love and love.graphics and love.image) then return end
  -- FrontFast144: FrontPpu's picture straight from the machine's tables (the same pixels, checked)
  lv.id = lv.id or love.image.newImageData(240, 160, "rgba8")
  local id = lv.id
  require("src.zelda.alttp.FrontFast144").toImageData(lv.S, id)
  if lv.img then lv.img:replacePixels(id) else
    lv.img = love.graphics.newImage(id)
    lv.img:setFilter("nearest", "nearest")
  end
end

-- the chosen file -> the game: the running game's slot goes on, another
-- slot starts a new game object on its save (straight to the castle title)
function M.choose(fe, k)
  local game, lv = fe.game, fe.live144
  local sl = lv.slots
  local sv = sl.saves[k]
  fe.chosenName = sv and sv.name or fe.chosenName
  game.front144File = k
  if not sl.host then
    if type(sv) == "table" and sv.name then game.playerName = sv.name end
    return "alttp"
  end
  local h = sl.host
  local id = slotId(sl, k)
  if not id or id == h.slot then
    fe.used = sv ~= nil
    return "alttp"
  end
  pcall(sl.SaveData.setActiveSlot, h.version, id)
  h.slot = id
  local o = {}
  for kk, vv in pairs(h.gameOpts or {}) do o[kk] = vv end
  o.save, o.slot, o.noFrontEnd = sv, id, true
  if h.gameOpts then h.gameOpts.save, h.gameOpts.slot = sv, id end
  local ok, ng = pcall(h.module.newGame, o)
  if ok and type(ng) == "table" then
    require("src.zelda.alttp.Front102").stopAudio(game)
    ng.front144File = k
    h.game = ng
    game.front144Swapped = ng
    return "swapped"
  end
  return "alttp"
end

-- FrontEnd's frame (true, pick) or nil when not live
function M.update(fe, input)
  local lv = fe.live144
  if not lv then return nil end
  local F = require("src.zelda.alttp.Front102")
  F.update(fe.game)
  local ok, err = pcall(M.step, lv, inputMask(input))
  if not ok then return M.fail(fe, err) end
  local okR, errR = pcall(render, lv)
  if not okR then return M.fail(fe, errR) end
  local pick, k = M.handover(lv)
  -- the 8 MB ROM string is let go once the front end hands over (made again for the next front end)
  if pick then romCache[fe.game.opts.cache or false] = nil end
  if pick == "alttp" then
    local r = M.choose(fe, k)
    fe.live144 = nil
    if r == "swapped" then return true, nil end
    return true, "alttp"
  elseif pick == "fs" then
    fe.live144 = nil
    return true, "fs"
  end
  return true, nil
end

-- the run stopped: the round-102 screens take over at CHOOSE A FILE
function M.fail(fe, err)
  fe.live144 = nil
  fe.game.front144Error = tostring(err)
  M.lastError = tostring(err)
  if fe.p102 then
    fe.game.bootDone = true
    fe.screen = "file"
  end
  return nil
end

function M.draw(fe)
  local lv = fe.live144
  if not (lv and lv.img) then return false end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(lv.img, 0, 0)
  return true
end

-- ---------------------------------------------------------------------------
-- the install (EXTRA): the routines the bridge calls / hooks are checked at
-- import; FrontEnd hands its frames over while the cartridge runs
-- ---------------------------------------------------------------------------
M.CHECK = {   -- first halfword of each routine (push / shift prologues)
  { 0x08067A18, 0xB500 }, { 0x080679F0, 0xB500 }, { 0x08011228, 0xB530 }, { 0x080112B8, 0xB510 },
  { 0x08067BBC, 0xB5F0 }, { 0x080679B0, 0x1C02 }, { 0x08134708, nil },
}

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local ok = true
  for _, c in ipairs(M.CHECK) do
    if c[2] and rom:u16(c[1] - 0x08000000) ~= c[2] then ok = false end
  end
  if check then check(ok, "frontlive144: the save / copy / erase / record routines' prologues") end
  return ok and { ok = true } or {}
end

function M.install(G)
  if G.frontlive144Installed then return end
  G.frontlive144Installed = true
  -- the file's record (its Four Swords flags) goes on with the game's own saves
  local sv0 = G.save
  if sv0 then
    function G:save(...)
      local tbl = sv0(self, ...)
      if type(tbl) == "table" and not M.disabled then
        local rec = self.front144Rec or (type(self.opts.save) == "table" and self.opts.save.front144Rec) or nil
        if type(rec) == "table" then tbl.front144Rec = rec end
      end
      return tbl
    end
  end
  local F = require("src.zelda.alttp.Front102")
  if F.frontlive144 then return end
  F.frontlive144 = true
  local st0, up0, dr0 = F.feStart, F.feUpdate, F.feDraw
  F.feStart = function(fe, ...)
    local r = st0(fe, ...)
    local g = fe.game
    local t = g and g.data and g.data.t and g.data.t[M.NAME]
    if not M.disabled and fe.p102 and t and t.ok and g.frontFirst and not g.bootDone then
      local ok, lv = pcall(M.start, fe)
      if ok and lv then fe.live144 = lv else g.front144Error = ok and "unavailable" or tostring(lv) end
    end
    return r
  end
  F.feUpdate = function(fe, input, ...)
    if fe.live144 then
      local done, pick = M.update(fe, input)
      if done then return done, pick end
    end
    return up0(fe, input, ...)
  end
  F.feDraw = function(fe, ...)
    if fe.live144 and M.draw(fe) then return true end
    return dr0(fe, ...)
  end
end

return M
