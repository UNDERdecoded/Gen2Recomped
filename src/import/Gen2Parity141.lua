-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 141, read off the player's ROM (field.gen2RomTables).
--
-- hud141 (every game)
--   caught     DrawEnemyHUD's `call CheckCaughtMon / jr z / ld hl, coord /
--              ld [hl], n`: the caught-before ball's cell and tile (Prism's
--              $5F at 0,3; Crystal's at 1,1).  Polished keeps its own
--              (hud140.polished.caught).
--   fixed      DrawPlayerHUD's own `ld hl, coord / ld [hl], n` writes before
--              its PrintPlayerHUD call (Prism: $74 at 9,11, $73 at 19,10,
--              $5E at 19,11), and the HP bar's row (DrawPlayerHP's cell), so
--              a tile the bar overwrites is skipped
--   attr       Polished only: _CGB_FinishBattleScreenLayout's FillBoxWithByte
--              boxes and single-tile writes (BG palette per cell)
-- polishedBT141
--   qty        BT_SelectQuantityToBuy's menu header (the box) and its display
--              routine's PrintNum format and " BP" string
-- prismArcade141 (Prism)
--   the Battle Arcade engine bank, from InitializeArcadeRun to the end of
--   BattleArcadeSets, plus the home routines it calls, as code the port's
--   SM83 runner (src/core/Sm83Lite133.lua) runs; the WRAM the routines use
--   (manifest RAM symbols, else their own operands); the hooks' addresses;
--   the texts and strings the score screens place.
-- Nothing here holds cartridge data; opcode values are the SM83 ISA.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym
local find = require("src.import.Gen2Parity137")._find
local cellOf = require("src.import.Gen2Parity140")._cellOf

local M = {}

local function w(c, i) return c[i] + c[i + 1] * 256 end
local function lohi(v) return v % 256, math.floor(v / 256) end

local function ram(x, name)
  local r = x.manifest and x.manifest.ramSymbols
  local v = r and tonumber(r[name])
  return v
end

local function callsTo(x, bank, a, span, target)
  local lo, hi = lohi(target)
  for p = a, a + span - 1 do
    local op = byte(x, bank, p)
    if (op == 0xCD or op == 0xC3) and byte(x, bank, p + 1) == lo and byte(x, bank, p + 2) == hi then return p end
  end
  return nil
end

-- ------------------------------------------------------------ hud141
local function caught(x)
  if x.version == "polishedcrystal" then return nil end
  local s, cc = sym(x, "DrawEnemyHUD"), sym(x, "CheckCaughtMon")
  if not (s and cc) then return nil end
  local lo, hi = lohi(cc.address)
  -- `call CheckCaughtMon / jr z, n / ld hl, coord / ld [hl], code`
  local p, c = find(x, s.bank, s.address, 0x40, { 0xCD, lo, hi, 0x28, false, 0x21, false, false, 0x36, false })
  local at, code
  if p then at, code = w(c, 2), c[4]
  else
    -- Gold / Silver / Crystal: DrawEnemyHUDBorder's `call CheckCaughtMon /
    -- ret z / ld hl, coord / ld [hl], n`
    local b = sym(x, "DrawEnemyHUDBorder")
    if not b then return nil end
    local p2, c2 = find(x, b.bank, b.address, 0x40, { 0xCD, lo, hi, 0xC8, 0x21, false, false, 0x36, false })
    if not p2 then return nil end
    at, code = w(c2, 1), c2[3]
  end
  local cell = cellOf(x, at)
  return cell and { x = cell.x, y = cell.y, code = code } or nil
end

local function fixed(x)
  if x.version == "polishedcrystal" then return nil end
  local s, pp = sym(x, "DrawPlayerHUD"), sym(x, "PrintPlayerHUD")
  if not (s and pp) then return nil end
  local stop = callsTo(x, s.bank, s.address, 0x30, pp.address)
  if not stop then return nil end
  local out = {}
  for p = s.address, stop - 1 do
    if byte(x, s.bank, p) == 0x21 and byte(x, s.bank, p + 3) == 0x36 then
      local cell = cellOf(x, word(x, s.bank, p + 1))
      if cell then out[#out + 1] = { x = cell.x, y = cell.y, code = byte(x, s.bank, p + 4) } end
    end
  end
  -- DrawPlayerHP's cell (`ld hl, coord / ld b, n / ... predef DrawPlayerHP`):
  -- the first tilemap load after PrintPlayerHUD
  local barRow
  for p = stop, stop + 0x10 do
    if byte(x, s.bank, p) == 0x21 then
      local cell = cellOf(x, word(x, s.bank, p + 1))
      if cell then barRow = cell.y break end
    end
  end
  if #out == 0 then return nil end
  return { tiles = out, barRow = barRow }
end

-- Polished's attribute map: FillBoxWithByte (hl, bc = rows:cols, a) and
-- `ld [coord], a` single tiles
local function attr(x)
  if x.version ~= "polishedcrystal" then return nil end
  local s, fb = sym(x, "_CGB_FinishBattleScreenLayout"), sym(x, "FillBoxWithByte")
  local am = sym(x, "wAttrmap", "wAttrMap") or (ram(x, "wAttrmap") and { address = ram(x, "wAttrmap") })
  if not (s and fb and am) then return nil end
  local lo, hi = lohi(fb.address)
  local out = {}
  local a = nil
  for p = s.address, s.address + 0x90 do
    local op = byte(x, s.bank, p)
    if op == 0x3E then a = byte(x, s.bank, p + 1)
    elseif op == 0xAF then a = 0 end
    if op == 0x21 and byte(x, s.bank, p + 3) == 0x01 and byte(x, s.bank, p + 6) == 0x3E
       and byte(x, s.bank, p + 8) == 0xCD and byte(x, s.bank, p + 9) == lo and byte(x, s.bank, p + 10) == hi then
      local d = word(x, s.bank, p + 1) - am.address
      if d >= 0 and d < 360 then
        out[#out + 1] = { x = d % 20, y = math.floor(d / 20), w = byte(x, s.bank, p + 4), h = byte(x, s.bank, p + 5),
          pal = byte(x, s.bank, p + 7) }
      end
    elseif op == 0xEA and a then
      local d = word(x, s.bank, p + 1) - am.address
      if d >= 0 and d < 360 then out[#out + 1] = { x = d % 20, y = math.floor(d / 20), w = 1, h = 1, pal = a } end
    end
  end
  return #out > 0 and out or nil
end

local function hud141(x)
  local out = { caught = caught(x), fixed = fixed(x), attr = attr(x) }
  return next(out) and out or nil
end

-- ------------------------------------------------------------ polishedBT141
local function str(x, bank, address)
  local cm
  local okc, c = pcall(x.readSourceTable, x, "charmap")
  if okc then cm = c end
  local out = {}
  for i = 0, 20 do
    local b = byte(x, bank, address + i)
    if not b or b == 0x50 or b == 0x53 then break end
    local ok, g = pcall(x.textGlyph, x, cm, b)
    if not (ok and type(g) == "string") or g:find("^{BYTE") then return nil end
    out[#out + 1] = g
  end
  return table.concat(out)
end

local function btQty(x)
  if x.version ~= "polishedcrystal" then return nil end
  local s = sym(x, "BT_SelectQuantityToBuy")
  local lm = sym(x, "LoadMenuHeader")
  if not (s and lm) then return nil end
  local ll, lh = lohi(lm.address)
  local p, c = find(x, s.bank, s.address, 0x20, { 0x21, false, false, 0xCD, ll, lh })
  if not p then return nil end
  local hdr = w(c, 1)
  -- MenuHeader: flags, y1, x1, y2, x2, dw display routine
  local y1, x1, y2, x2 = byte(x, s.bank, hdr + 1), byte(x, s.bank, hdr + 2), byte(x, s.bank, hdr + 3), byte(x, s.bank, hdr + 4)
  local disp = word(x, s.bank, hdr + 5)
  local pn = sym(x, "PrintNum")
  if not (x1 and disp and pn) then return nil end
  local nl, nh = lohi(pn.address)
  local out = { x1 = x1, y1 = y1, x2 = x2, y2 = y2 }
  local p2, c2 = find(x, s.bank, disp, 0x10, { 0x01, false, false, 0xCD, nl, nh })
  if p2 then out.digits, out.bytes = c2[1] % 32, c2[2] end
  local p3, c3 = find(x, s.bank, disp, 0x14, { 0x11, false, false, 0xF7 })
  if p3 then out.suffix = str(x, s.bank, w(c3, 1)) end
  return (out.digits and out.suffix) and { qty = out } or nil
end

-- ------------------------------------------------------------ prismArcade141
-- the code the runner needs: every instruction reachable from `entries`,
-- with Prism's inline-byte rsts ($08 farcall: 3 bytes, $20 predef: 1 byte)
-- stepped over and not followed (the runner gives them natively), and the
-- hooked addresses left out
local function reach(x, entries, skip, predefIds)
  local ranges, seen, queue = {}, {}, {}
  local function add(b, a)
    if not a or a >= 0x8000 then return end
    if a < 0x4000 then b = 0 end
    local k = b * 65536 + a
    if skip[k] or seen[k] then return end
    seen[k] = true
    queue[#queue + 1] = { b, a }
  end
  for _, e in ipairs(entries) do add(e[1], e[2]) end
  local guard = 0
  while #queue > 0 and guard < 600 do
    guard = guard + 1
    local e = table.remove(queue, 1)
    local b, a = e[1], e[2]
    for _ = 1, 400 do
      local op = byte(x, b, a)
      if not op then break end
      local n = H.len(x, op)
      if op == 0xE7 or op == 0xD7 then n = 2 end
      if op == 0xE7 and predefIds then predefIds[(byte(x, b, a + 1) or 0) % 128] = true end
      local bb = a < 0x4000 and 0 or b
      ranges[bb] = ranges[bb] or {}
      table.insert(ranges[bb], { a, a + n - 1 })
      if op == 0xCD or op == 0xC3 or op == 0xC4 or op == 0xCC or op == 0xD4 or op == 0xDC
         or op == 0xC2 or op == 0xCA or op == 0xD2 or op == 0xDA then
        add(b, word(x, b, a + 1))
      elseif op == 0x18 or op == 0x20 or op == 0x28 or op == 0x30 or op == 0x38 then
        local d = byte(x, b, a + 1)
        add(b, a + 2 + (d > 127 and d - 256 or d))
      elseif op == 0xDF or op == 0xEF then
        add(0, op - 0xC7)
      elseif op == 0xCF then
        add((byte(x, b, a + 1) or 0) % 128, word(x, b, a + 2))
      end
      a = a + n
      if op == 0xC9 or op == 0xC3 or op == 0x18 or op == 0xE9 or op == 0xD9 then break end
      if op == 0xCF and (byte(x, b, a - 3) or 0) >= 0x80 then break end
      if op == 0xE7 and (byte(x, b, a - 1) or 0) >= 0x80 then break end
    end
  end
  local out = {}
  for b, list in pairs(ranges) do
    table.sort(list, function(p, q) return p[1] < q[1] end)
    local merged = {}
    for _, r in ipairs(list) do
      local last = merged[#merged]
      if last and r[1] <= last[2] + 1 then last[2] = math.max(last[2], r[2])
      else merged[#merged + 1] = { r[1], r[2] } end
    end
    for _, r in ipairs(merged) do out[#out + 1] = { bank = b, from = r[1], to = r[2] } end
  end
  return out
end

local function hexOf(x, bank, from, to)
  local t = {}
  for p = from, to do t[#t + 1] = string.format("%02x", byte(x, bank, p) or 0) end
  return table.concat(t)
end

-- the routines the runner gives natively (by name, so no address is assumed)
local HOOK_NAMES = { "Random", "GetBaseData", "GetPokemonName", "PlaceText", "PlaceString", "TextBox",
  "DelayFrames", "DelayFrame", "GetJoypad", "WaitPlaySFX", "PlayWaitSFX", "WaitSFX", "ApplyTilemapInVBlank",
  "PlaySFX", "PrintNum", "CopyBytes", "PrintText" }
local FAR_NAMES = { "ReadStopwatch", "PrintStopwatchValue", "CalcExpAtLevel", "RestoreAllPP" }

local function prismArcade(x)
  if x.version ~= "prism" then return nil end
  local run, over = sym(x, "InitializeArcadeRun"), sym(x, "ArcadeRunOver")
  local inc, start = sym(x, "IncrementArcadeRoundCounter"), sym(x, "StartArcadeBattle")
  local score, ib = sym(x, "ScoreArcadeBattle"), sym(x, "InitializeArcadeBattle")
  local sets = sym(x, "BattleArcadeSets")
  local legal = sym(x, "BattleArcadeLobby_LegalityCheck")
  local pd = sym(x, "PredefPointers")
  if not (run and over and inc and start and score and ib and sets and pd) then return nil end
  local bank = run.bank
  -- the engine's end: the first symbol after BattleArcadeSets in its bank
  local stop = 0x8000
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and tonumber(loc[1]) == bank then
      local a = tonumber(loc[2])
      if a and a > sets.address and a < stop and not name:find("^BattleArcadeSets") then stop = a end
    end
  end
  local out = { bank = bank, entries = {
    run = run.address, inc = inc.address, start = start.address, init = ib.address,
    score = score.address, over = over.address } }
  -- StartArcadeBattle: `call InitializeArcadeBattle / ld a, 1 / ldh [hScriptVar], a /
  -- predef StartBattle` -- the runner resumes after the predef
  local p0 = find(x, bank, start.address, 12, { 0xE7, false })
  if not p0 then return nil end
  out.entries.after = p0 + 2
  -- the hooks
  out.hooks, out.far = {}, {}
  local skip = {}
  for _, n in ipairs(HOOK_NAMES) do
    local s = sym(x, n)
    if s and s.address < 0x4000 then out.hooks[n] = s.address skip[s.address] = true end
  end
  for _, n in ipairs(FAR_NAMES) do
    local s = sym(x, n)
    if s then out.far[n] = { bank = s.bank, address = s.address } skip[s.bank * 65536 + s.address] = true end
  end
  -- the predefs the engine calls (and the code it reaches calls): id -> bank
  -- / address / name; the arithmetic ones run as code
  out.predefs = {}
  local RUN_PREDEF = { Multiply = true, DivideLong = true, FlagAction = true, Divide = true }
  local entries = {}
  local function addPredef(id)
    if out.predefs[id] then return end
    local t = pd.address + id * 3
    local pb, pa = byte(x, pd.bank, t), word(x, pd.bank, t + 1)
    if not (pb and pa) then return end
    local name
    for _, n in ipairs({ "Multiply", "DivideLong", "Divide", "FlagAction", "PrintBigNumber",
        "CalcPkmnStats", "FillPP", "StartBattle" }) do
      local s = sym(x, n)
      if s and s.address == pa and (pa < 0x4000 or s.bank == pb) then name = n break end
    end
    out.predefs[id] = { bank = pb, address = pa, name = name }
    if name and RUN_PREDEF[name] then entries[#entries + 1] = { pb, pa } end
  end
  for p = run.address, stop - 1 do
    if byte(x, bank, p) == 0xE7 then addPredef(byte(x, bank, p + 1) % 128) end
  end
  -- every bank-0 call from the engine's range
  for p = run.address, stop - 1 do
    local op = byte(x, bank, p)
    if op == 0xCD or op == 0xC3 then
      local t = word(x, bank, p + 1)
      if t and t < 0x4000 and t >= 0x100 then entries[#entries + 1] = { 0, t } end
    elseif op == 0xDF then entries[#entries + 1] = { 0, 0x18 }
    elseif op == 0xEF then entries[#entries + 1] = { 0, 0x28 } end
  end
  local reached
  for _ = 1, 4 do
    local ids = {}
    local before = #entries
    reached = reach(x, entries, skip, ids)
    for id in pairs(ids) do addPredef(id) end
    if #entries == before then break end
  end
  local chunks = { { bank = bank, from = run.address, to = stop - 1 } }
  for _, r in ipairs(reached) do
    if not (r.bank == bank and r.from >= run.address and r.to < stop) then chunks[#chunks + 1] = r end
  end
  out.code = {}
  local total = 0
  for _, r in ipairs(chunks) do
    out.code[#out.code + 1] = { bank = r.bank, start = r.from, hex = hexOf(x, r.bank, r.from, r.to) }
    total = total + (r.to - r.from + 1)
  end
  if total > 0x8000 then
    pcall(function() require("src.core.Logger").warn("prismArcade141: code too large (" .. total .. " bytes)") end)
    return nil
  end
  out.codeBytes = total
  -- WRAM: the manifest's names, else the routines' own operands
  local R = {}
  for _, n in ipairs({ "wBattleArcadeCurrentRound", "wBattleArcadeDifficulty", "wBattleArcadeMaxRound",
      "wBattleArcadeMaxScore", "wBattleArcadeRoundScore", "wBattleArcadeRunData", "wBattleArcadeTickets",
      "wPartyMon1", "wPartyCount", "wPartyMonNicknames", "wOTPartyCount", "wOTPartyMon1", "wOTPartyMonNicknames",
      "wPokedexSeen", "wBattleResult", "wOtherTrainerClass", "wOtherTrainerID", "wBattleType",
      "wInBattleTowerBattle", "wTilemap", "wTileMap" }) do
    R[n] = ram(x, n)
  end
  -- CopyArcadeParty: `ld hl, wPartyMons / ld bc, PARTYMON_STRUCT_LENGTH / ld de, wPartyCount`
  local cp = sym(x, "CopyArcadeParty")
  if cp then
    local p, c = find(x, cp.bank, cp.address, 0x20, { 0x21, false, false, 0x01, false, 0x00, 0x11, false, false })
    if p then
      R.wPartyMon1 = R.wPartyMon1 or w(c, 1)
      out.structLen = c[3]
      R.wPartyCount = R.wPartyCount or w(c, 4)
    end
  end
  if not (R.wPartyMon1 and R.wOTPartyCount and R.wBattleArcadeCurrentRound) then return nil end
  out.ram = R
  out.structLen = out.structLen or 0x30
  -- the eligibility level (`ld a, [hl] / add hl, de / cp n`)
  if legal then
    local p, c = find(x, legal.bank, legal.address, 0x40, { 0x7E, 0x19, 0xFE, false })
    if p then out.minLevel = c[1] end
  end
  -- the class / id / battle type / tower byte LoadArcadeTrainerData writes are
  -- read back out of the runner's WRAM after the run
  -- the texts: every `ld de, ptr` handed to PlaceText / PlaceString, and the
  -- win / loss text pointers (`ld hl, wWinTextPointer / ld a, lo / ld [hl+], a`)
  local P = {}
  local pt, ps = sym(x, "PlaceText"), sym(x, "PlaceString")
  for p = run.address, stop - 1 do
    if byte(x, bank, p) == 0x11 then
      local de = word(x, bank, p + 1)
      local nxt = byte(x, bank, p + 3)
      local tgt = (nxt == 0xCD) and word(x, bank, p + 4) or nil
      if tgt and de and de >= 0x4000 and de < 0x8000 then
        if pt and tgt == pt.address and not P[de] then
          P[de] = H.prismText(x, bank, de)
        elseif ps and tgt == ps.address and not P[de] then
          P[de] = str(x, bank, de)
        end
      end
    end
  end
  local lt = sym(x, "LoadArcadeTrainerData")
  if lt then
    local p, c = find(x, lt.bank, lt.address, 0x30, { 0x3E, false, 0x22, 0x3E, false, 0x22, 0x3E, false, 0x22, 0x36, false })
    if p then
      local win, loss = c[1] + c[2] * 256, c[3] + c[4] * 256
      out.winText = H.prismText(x, bank, win)
      out.lossText = H.prismText(x, bank, loss)
    end
  end
  -- ChooseThreePartyMonsForBattle's confirm line (`ld hl, text / call PrintText`)
  local ch, pr = sym(x, "ChooseThreePartyMonsForBattle"), sym(x, "PrintText")
  if ch and pr then
    local pl, ph = lohi(pr.address)
    local p, c = find(x, ch.bank, ch.address, 0x80, { 0x21, false, false, 0xCD, pl, ph })
    if p then out.confirmText = H.prismText(x, ch.bank, w(c, 1)) end
    out.pickCount = 3
    local p2, c2 = find(x, ch.bank, ch.address, 0x60, { 0x34, 0x7E, 0xFE, false })
    if p2 then out.pickCount = c2[1] end
  end
  out.texts = P
  return out
end

function M.register(T)
  T.readers.hud141 = hud141
  T.readers.polishedBT141 = btQty
  T.readers.prismArcade141 = prismArcade
end

M._hud141, M._btQty, M._prismArcade = hud141, btQty, prismArcade
return M
