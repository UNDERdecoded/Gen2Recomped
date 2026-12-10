-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 118: the park minigame, the QR code signs and smelting, read
-- off the player's ROM for src/script/Gen2PrismField118.lua.  Nothing here
-- holds cartridge data: every table is found through the routine that uses
-- it, and a cartridge without that routine contributes nothing.
--
--   field.prismParity.park118   (extender "park118")
--     games    StartParkMinigameScript's table (`ld de, <games>` after `add
--              hl, hl / add hl, hl`): rows of price (x the `ld bc, n` of
--              CheckParkMinigameMoney), minutes, Park Balls, encounter table
--              ($FF = the time of day)
--     tables   GenerateParkSpot's `ld bc, 5 / ld a, [table index] / ld hl,
--              <tables>`: rows of mon chance (%), mon list, item list; each
--              list `db chance, value` summing to 100
--     tiers    GenerateParkSpot's `add a, lo / adc a, hi` table: the ball an
--              item spot's tier gives
--     level    GenerateParkSpot's `and m / add a, n`: the level is max party
--              level x (n + Random & m) / 100
--     cooldown ResetParkSpot's `and m / add a, n`: seconds a spot rests
--     balls    GiveInitialParkBalls' list: `db item, dw count` to $FF, the
--              first row's count being hScriptVar (the Park Balls bought),
--              the rest the kept-ball stocks StoreAndRemoveParkBalls fills
--     map      ParkGameOverworldLoop's `cp group / cp number`: leaving it
--              ends the game
--   blockOps (asm blocks, from RomExtractorGen2's script walk) -- the IR
--   carries the kind; the runtime has the tables above:
--     park_start   StartParkMinigameScript's block (+ the time-up script)
--     park_nick    `ld hl, nicknames - 11 / ld bc, 11 / ... / call CopyName1`
--     park_wild    the spot's species / level into the wild-battle bytes
--     park_reset   `call ResetParkSpot / ld hl, 0 / ret`
--     park_item    `call ResetParkSpot ... call ReceiveItem` (+ the bag-full
--                  script)
--     park_gen     `call GenerateParkSpot / ld hl, ParkSpotScript / ret`
--     qr           GetHalfwordVar / DecompressWRA6 / Request1bpp, the tile
--                  block written at `ld hl, wTilemap + n` (`ld b, h / ld c, w`)
--     ash          `ld bc, <amount> / farcall GiveAsh`
--   field.prismParity.qr118   QRCodeScript's `loadarray` rows: each sign's
--                  LZ 1bpp picture, decoded to a PNG under assets/generated
--   field.prismParity.smelt118  GiveAsh's `ld de, <ash>` and the cap it
--                  compares against (`ld bc, <cap> / call CompareFunds`)

local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end

-- the first `op` at or after a symbol, within n bytes: its address
local function find(x, s, pattern, n)
  for at = s.address, s.address + (n or 64) do
    local hit = true
    for i, v in ipairs(pattern) do
      if v ~= false and byte(x, s.bank, at + i - 1) ~= v then hit = false break end
    end
    if hit then return at end
  end
  return nil
end

local function mapIdOf(x, group, number)
  local index = x:gen2MapIndex()
  local entry = index and index[group * 256 + number]
  if not entry then return nil end
  for id, def in pairs(x._gen2MapDefs or {}) do
    if type(def) == "table" and def.label == entry.label then return id end
  end
  return nil
end

local function text(x, bank, address)
  local cm
  pcall(function() cm = x:readSourceTable("charmap") end)
  local ok, s = pcall(x.decodeGen2TextAt, x, bank, address, cm, true)
  return ok and type(s) == "string" and s ~= "" and s or nil
end

-- rows `db chance, value` until the chances reach 100 (RandomPercentage is
-- 0..99 and the walk `sub [hl] / ret c`s)
local function percentList(x, bank, at)
  local rows, sum = {}, 0
  for _ = 1, 32 do
    local c, v = byte(x, bank, at), byte(x, bank, at + 1)
    if not (c and v) then return nil end
    rows[#rows + 1] = { c, v }
    sum = sum + c
    at = at + 2
    if sum >= 100 then return rows end
  end
  return nil
end

-- ---------------------------------------------------------------------------
-- the park's tables
local function park(x)
  local start = x:symbol("StartParkMinigameScript")
  local gen = x:symbol("GenerateParkSpot")
  local reset = x:symbol("ResetParkSpot")
  local give = x:symbol("GiveInitialParkBalls")
  local loop = x:symbol("ParkGameOverworldLoop")
  local money = x:symbol("CheckParkMinigameMoney")
  if not (start and gen and reset and give and loop and money) then return nil end
  local out = {}
  -- games: `add hl, hl / add hl, hl / ld de, <games>`
  local at = find(x, start, { 0x29, 0x29, 0x11 }, 32)
  if not at then return nil end
  local games = word(x, start.bank, at + 3)
  -- the price unit: CheckParkMinigameMoney's `ld e, a / ld d, 0 / ld bc, n`
  local m = find(x, money, { 0x5F, 0x16, 0x00, 0x01 }, 8)
  out.priceUnit = m and word(x, money.bank, m + 4) or nil
  -- tables: GenerateParkSpot's `ld bc, n / ld a, [index] / ld hl, <tables>`
  local t = find(x, gen, { 0x01, false, 0x00, 0xFA, false, false, 0x21 }, 16)
  if not (t and out.priceUnit) then return nil end
  local rowSize = byte(x, gen.bank, t + 1)
  local tables = word(x, gen.bank, t + 7)
  out.tableIndex = word(x, gen.bank, t + 4)
  if not (rowSize == 5 and tables) then return nil end
  -- the games run up to the tables, the tables up to their first list
  out.games = {}
  for i = 0, 15 do
    local a = games + i * 4
    if a + 4 > tables then break end
    out.games[i + 1] = { price = byte(x, start.bank, a), minutes = byte(x, start.bank, a + 1),
                         balls = byte(x, start.bank, a + 2), table = byte(x, start.bank, a + 3) }
  end
  out.tables = {}
  local firstList
  for i = 0, 15 do
    local a = tables + i * 5
    if firstList and a >= firstList then break end
    local chance, mons, items = byte(x, gen.bank, a), word(x, gen.bank, a + 1), word(x, gen.bank, a + 3)
    if not (chance and mons and items and mons >= 0x4000 and items >= 0x4000) then break end
    firstList = math.min(firstList or mons, mons, items)
    local monRows, itemRows = percentList(x, gen.bank, mons), percentList(x, gen.bank, items)
    if not (monRows and itemRows) then return nil end
    local row = { chance = chance, mons = {}, items = {} }
    for k, r in ipairs(monRows) do row.mons[k] = { r[1], string.format("SPECIES_%03d", r[2]) } end
    for k, r in ipairs(itemRows) do row.items[k] = { r[1], r[2] } end
    out.tables[i] = row
  end
  if not out.tables[0] then return nil end
  -- level: `call Random / and m / add a, n / ldh [hMultiplier], a`
  local lv = find(x, gen, { 0xE6, false, 0xC6, false, 0xE0 }, 64)
  if lv then out.level = { mask = byte(x, gen.bank, lv + 1), base = byte(x, gen.bank, lv + 3) } end
  -- the tier table: `add a, lo / ld l, a / adc a, hi / sub l / ld h, a`
  local tt = find(x, gen, { 0xC6, false, 0x6F, 0xCE, false, 0x95, 0x67 }, 160)
  local cap = find(x, gen, { 0xFE, false, 0x38, 0x02, 0x3E }, 160)
  if tt and cap then
    local addr = byte(x, gen.bank, tt + 1) + byte(x, gen.bank, tt + 4) * 256
    local n = byte(x, gen.bank, cap + 1)
    out.tiers = {}
    for i = 0, n - 1 do out.tiers[i + 1] = string.format("ITEM_%03d", byte(x, gen.bank, addr + i)) end
  end
  -- cooldown: ResetParkSpot's `and m / add a, n`
  local cd = find(x, reset, { 0xE6, false, 0xC6 }, 32)
  if cd then out.cooldown = { mask = byte(x, reset.bank, cd + 1), base = byte(x, reset.bank, cd + 3) } end
  -- the ball list: `ld hl, <list>` in GiveInitialParkBalls, 3-byte rows
  local bl = find(x, give, { 0x21 }, 8)
  local list = bl and word(x, give.bank, bl + 1)
  -- hScriptVar: the start block's own `ldh a, [n]`
  local var = byte(x, start.bank, start.address + 1) == 0xF0
    and { address = 0xFF00 + byte(x, start.bank, start.address + 2) } or nil
  if not (list and var) then return nil end
  out.balls = {}
  for i = 0, 15 do
    local id = byte(x, give.bank, list + i * 3)
    if not id or id == 0xFF then break end
    local ptr = word(x, give.bank, list + i * 3 + 1)
    out.balls[#out.balls + 1] = { item = string.format("ITEM_%03d", id),
                                  fromVar = ptr == var.address or nil,
                                  stock = ptr ~= var.address and string.format("%04X", ptr) or nil }
  end
  -- the park map: `cp group / jr nz / ld a, [hl] / cp number`
  local mp = find(x, loop, { 0xFE, false, 0x20, false, 0x7E, 0xFE }, 32)
  if mp then out.map = mapIdOf(x, byte(x, loop.bank, mp + 1), byte(x, loop.bank, mp + 6)) end
  -- the spot the script asked about and its four bytes: LoadCurrentParkSpot
  -- `ldh a, [hScriptVar] / ld [<spot>], a / call GetParkSpotAddress / ld de,
  -- <buffer> / ld bc, 4 / rst CopyBytes`; the texts print these bytes by the
  -- names the importer gave their addresses
  local lcs = x:symbol("LoadCurrentParkSpot")
  if lcs and byte(x, lcs.bank, lcs.address + 2) == 0xEA and byte(x, lcs.bank, lcs.address + 8) == 0x11 then
    local spot, buf = word(x, lcs.bank, lcs.address + 3), word(x, lcs.bank, lcs.address + 9)
    local function nm(a) local ok, n = pcall(x.gen2RamName, x, a) return ok and n or nil end
    out.ram = { spot = spot, buffer = buf, names = { nm(spot), nm(buf), nm(buf + 1), nm(buf + 2), nm(buf + 3) } }
  end
  -- the spots: InitializeParkMinigame's `ld bc, 4 / ld d, n` loop
  local ini = x:symbol("InitializeParkMinigame")
  local sp = ini and find(x, ini, { 0x01, 0x04, 0x00, 0x16 }, 48)
  out.spots = sp and byte(x, ini.bank, sp + 4) or nil
  if not (out.map and out.level and out.tiers and out.cooldown and out.ram and out.spots) then return nil end
  return out
end

-- ---------------------------------------------------------------------------
-- QR code signs: QRCodeScript's `loadarray <table>, 4` rows, `dw gfx, text`
local function qr(x)
  local s = x:symbol("QRCodeScript")
  if not s then return nil end
  local commands = require("src.import.Gen2ScriptOps").commandsFor(x.version)
  local op = byte(x, s.bank, s.address)
  local command = op and commands[op + 1]
  if not (command and command[1] == "loadarray") then return nil end
  local tbl, size = word(x, s.bank, s.address + 1), byte(x, s.bank, s.address + 3)
  if not (tbl and size == 4) then return nil end
  local ImageWriter = require("src.import.ImageWriter")
  local out, first = {}, nil
  for i = 0, 31 do
    local a = tbl + i * 4
    if first and a >= first then break end
    local gfx = word(x, s.bank, a)
    if not (gfx and gfx >= 0x4000 and gfx < 0x8000) then break end
    first = math.min(first or gfx, gfx)
    local raw = x:gen2LzAt(s.bank, gfx, 128, true)
    if not raw then break end
    local key = string.format("%04X", gfx)
    local rel = "prism_qr/" .. key .. ".png"
    local ok = pcall(function()
      x:saveImage(ImageWriter.decode1bpp(raw, 32, 32), rel)
    end)
    if ok then out[key] = "assets/generated/" .. rel end
  end
  return next(out) and out or nil
end

-- GiveAsh: `ld a, w / ld de, <ash> / call AddFunds / ld a, w / ld bc, <cap>
-- / call CompareFunds`
local function smelt(x)
  local s = x:symbol("GiveAsh")
  if not s then return nil end
  if byte(x, s.bank, s.address) ~= 0x3E or byte(x, s.bank, s.address + 2) ~= 0x11
     or byte(x, s.bank, s.address + 5) ~= 0xCD or byte(x, s.bank, s.address + 8) ~= 0x3E
     or byte(x, s.bank, s.address + 10) ~= 0x01 then return nil end
  local width = byte(x, s.bank, s.address + 1)
  local capAt = word(x, s.bank, s.address + 11)
  local cap = 0
  for i = 0, width - 1 do cap = cap * 256 + (byte(x, s.bank, capAt + i) or 0) end
  return { address = word(x, s.bank, s.address + 3), width = width, cap = cap }
end

-- Key items whose ItemEffects routine queues a script (SmelterItem: `ld a,
-- [wBattleMode] / and a / ld a, <bank> / ld hl, <script> / jr z, .. / call
-- FarQueueScript`): item -> the script's label, as the script pool names it
local function itemScripts(x)
  local t, fq = x:symbol("ItemEffects"), x:symbol("FarQueueScript")
  if not (t and fq) then return nil end
  local out = {}
  for i = 0, 254 do
    local p = word(x, t.bank, t.address + i * 2)
    if p and p >= 0x4000 and p < 0x8000 and byte(x, t.bank, p) == 0xFA and byte(x, t.bank, p + 3) == 0xA7
       and byte(x, t.bank, p + 4) == 0x3E and byte(x, t.bank, p + 6) == 0x21 and byte(x, t.bank, p + 9) == 0x28
       and byte(x, t.bank, p + 11) == 0xCD and word(x, t.bank, p + 12) == fq.address then
      local bank, at = byte(x, t.bank, p + 5), word(x, t.bank, p + 7)
      out[string.format("ITEM_%03d", i + 1)] = string.format("S%02X_%04X", bank, at)
    end
  end
  return next(out) and out or nil
end

function M.register(P)
  P.extenders[#P.extenders + 1] = function(x)
    local ok, v = pcall(itemScripts, x)
    if ok and v then return "itemScripts118", v end
  end
  P.extenders[#P.extenders + 1] = function(x)
    local ok, v = pcall(park, x)
    if ok and v then return "park118", v end
  end
  P.extenders[#P.extenders + 1] = function(x)
    local ok, v = pcall(qr, x)
    if ok and v then return "qr118", v end
  end
  P.extenders[#P.extenders + 1] = function(x)
    local ok, v = pcall(smelt, x)
    if ok and v then return "smelt118", v end
  end
end

-- ---------------------------------------------------------------------------
-- the inline blocks, recognised by their bytes (called from
-- RomExtractorGen2's script walk, Prism only)
function M.blockOps(x, bank, address, pool)
  local ok, out = pcall(function()
    local function b(i) return byte(x, bank, address + i) end
    local function w(i) return word(x, bank, address + i) end
    local function sym(n) return x:symbol(n) end
    local function calls(i, name)
      local s = sym(name)
      return s and b(i) == 0xCD and w(i + 1) == s.address
    end
    local function farcalls(i, name)
      local s = sym(name)
      return s and b(i) == 0xCF and (b(i + 1) % 0x80) == s.bank and w(i + 2) == s.address
    end
    local function queue(target)
      if not (pool and target) then return nil end
      local okQ, label = pcall(x.gen2QueueScript, x, bank, target, pool)
      return okQ and label or nil
    end
    -- the park start: `ldh a, [hScriptVar] / ld l, a / xor a / ...`, then
    -- `ld de, <games>`, and CheckParkMinigameMoney called
    local games = sym("StartParkMinigameScript")
    if games and bank == games.bank and address == games.address + 1 and calls(15, "CheckParkMinigameMoney") then
      local up, over = sym("ParkMinigameTimeUpScript"), sym("ParkGameOverScript")
      return { "park_start", up and queue(up.address) or nil, over and queue(over.address) or nil }
    end
    -- the nickname: `ld hl, n / ld bc, 11 / ldh a, [hScriptVar] / rst $18 /
    -- ld d, h / ld e, l / call CopyName1`
    if b(0) == 0x21 and b(3) == 0x01 and w(4) == 11 and b(6) == 0xF0 and b(8) == 0xDF
       and b(9) == 0x54 and b(10) == 0x5D and calls(11, "CopyName1") then
      local c1 = sym("CopyName1")
      local into
      for i = 0, 8 do
        if byte(x, c1.bank, c1.address + i) == 0x21 then into = word(x, c1.bank, c1.address + i + 1) break end
      end
      -- the buffer by the name the importer gives that address
      local okN, nm = pcall(x.gen2RamName, x, into or 0)
      local which = okN and type(nm) == "string" and tonumber(nm:match("^wStringBuffer(%d)$")) or nil
      return { "park_nick", which or 1 }
    end
    -- the spot's battle: `ld hl, <spot> / ld a, [hl+] / ld [species], a /
    -- ld a, [hl] / ld [level], a / call ScriptStopASM`
    if b(0) == 0x21 and b(3) == 0x2A and b(4) == 0xEA and b(7) == 0x7E and b(8) == 0xEA
       and calls(11, "ScriptStopASM") then
      local load = sym("LoadCurrentParkSpot")
      if load and bank == load.bank then return { "park_wild" } end
    end
    -- `ld a, [spot] / call ResetParkSpot / ld hl, 0 / ret`
    if b(0) == 0xFA and calls(3, "ResetParkSpot") and b(6) == 0x21 and w(7) == 0 and b(9) == 0xC9 then
      return { "park_reset" }
    end
    -- the item spot: ResetParkSpot then ReceiveItem, `ld hl, <full> / pop bc
    -- / ret nc`
    if b(0) == 0x21 and b(3) == 0x2A and calls(10, "ResetParkSpot") then
      for i = 13, 40 do
        if calls(i, "ReceiveItem") then
          local full
          if b(i + 3) == 0x21 then full = queue(w(i + 4)) end
          -- the quantity's byte: `ld a, d / ld [<qty>], a` before the call
          local qty
          for j = 13, i do
            if b(j) == 0x7A and b(j + 1) == 0xEA then qty = w(j + 2) break end
          end
          local okN, qn = pcall(x.gen2RamName, x, qty or 0)
          return { "park_item", full, okN and qn or nil }
        end
      end
    end
    -- `ld a, [spot] / ldh [hScriptVar], a / call GenerateParkSpot / ld hl,
    -- ParkSpotScript / ret`
    if b(0) == 0xFA and b(3) == 0xE0 and calls(5, "GenerateParkSpot") then
      return { "park_gen" }
    end
    -- the QR sign: GetHalfwordVar, DecompressWRA6, ..., the tile block
    if farcalls(0, "GetHalfwordVar") and calls(4, "DecompressWRA6") then
      -- wTilemap: ClearTileMapNoDelay's own `ld hl, n`
      local ctm = sym("ClearTileMapNoDelay")
      local map = ctm and byte(x, ctm.bank, ctm.address) == 0x21
        and { address = word(x, ctm.bank, ctm.address + 1) } or nil
      for i = 8, 40 do
        if b(i) == 0x21 and b(i + 3) == 0x11 and b(i + 6) == 0x3E and b(i + 8) == 0x06 and b(i + 10) == 0x0E then
          local at = w(i + 1) - (map and map.address or 0)
          if not map or at < 0 or at >= 360 then return nil end
          return { "qr", at % 20, math.floor(at / 20), b(i + 11), b(i + 9) }
        end
      end
    end
    -- smelting: `ld bc, <amount> / farcall GiveAsh`
    if b(0) == 0x01 and farcalls(3, "GiveAsh") then
      local okN, an = pcall(x.gen2RamName, x, w(1))
      return { "ash", w(1), okN and an or nil }
    end
    return nil
  end)
  return ok and out or nil
end

return M
