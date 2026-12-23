-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 17'S IMPORT PIECE (cacheVersion 18): THE BATTLE PRESENTATION'S DATA.
-- No love.* here. XD ships the same KIND of .wzx battle sequences Colosseum does (1,412 wzx_* archives
-- on the USA disc: record header, sequence header, typed records), but its parser was rewritten
-- (src/xd/XdWzxWalk: 0x70-byte headers, f32 key times, a 0x20-byte sequence head, XD's own particle
-- banks - Xd17Bank). Xd17Seq turns each file into the records battle/fx/Fx1Import writes for a Colosseum
-- file, so the Colosseum players (battle/fx/SeqPlayer1, MoveFx1, FaintFx1, Cam37Battle, ShadowReveal ...)
-- run XD's sequences from the same documents in the XD cache.
--
-- What CHANGED in XD's start.dol (read on the disc, code addresses of the USA disc):
--   * THE SEQUENCE LOOKUP 0x801D29A8 (handler, id, kind 1..4, variant) returns a SEQUENCE INDEX into
--     the 8-byte table 0x804100F0 { u32 wzx archive id, u32 file = entry << 16 | 0x20 << 8 } (read by
--     0x801D16D4 / 0x801D2988 / 0x80205FF4). Colosseum's 0x1C-byte move rows held the pairs inline.
--       - kinds 1..3 (attack / damage / special): u16 x 3 rows of 6 bytes by MOVE id at 0x8040C5C8
--         (count r13 - 0x7938); a non-zero variant then looks in the 10-byte rows at 0x8040E048
--         { u8 variant, u16 move, u16 seq x 3 } (count r13 - 0x7918: Ice Ball / Rollout / Fury
--         Cutter's later hits, Weather Ball's weathers, Present ...).
--       - kind 4 (the battle events: balls, statuses, the Shadow sequences, intros ...): u16 by event id
--         at 0x8040DDC0 (count r13 - 0x7920) - the SAME numbering as Colosseum's 0x803727C8 (0x25
--         wzx_dark_pokemon, 0x4A wzx_evolution_start, 0x87 wzx_hyper_pokemon, 0xA0 wzx_dark_pokemon_look).
--       - when the handler is a POKeMON (+0x56), first the species' own rows at 0x8040E1F8
--         { u8 variant, u16 species (handler +0x04, the game's Gen 3 index), u16 move, u16 seq },
--         rows [1, 0x236) kind 1, [0x238, 0x2AB) kind 2, [0x2AD, 0x338) kind 3; a variant below
--         0x801D131C's count uses [0x33C, 0x359) / [0x35D, 0x361) instead (Fury Cutter's strikes,
--         Magnitude, Swallow's second ...).
--   * THE .pkx MOTION ROWS (0xD0 bytes from +0x84, read in place: handler +0x9C): +0x00 the timing
--     count, +0x04 the part count, +0x0C.. the timings as f32 SECONDS (timing 0 = +0x0C, 0 on the disc;
--     0x801DDDE0 reads row + 0x0C + 4 k; 0x801D2D08: which 1 = +0x10, 3 / 4 = +0x08 + 4 x count), +0x4C + 4 x slot the joint words (0x801D48B4, slot 0x10 = the
--     model's own), +0x8C the parts { u32 kind, u32 animation } (0x801D46B4 -> 0x801D58B8).
--     Colosseum's rows: +0x0C.. u32 TICKS (half frames). Written here in Cam36's shape (ticks =
--     seconds x 120), so its camera code reads them unchanged.
-- Written (the XD cache; nothing in the repo):
--   colosseum_fx1.lua (+ colosseum_fx1/x<n>.xbk: XD's particle banks, Xd17Bank), colosseum_fx8.lua (the
--   ends + XD's species / variant rows), colosseum_wzx33.lua (the move table in round 33's shape: { attack,
--   damage, third } pairs by move id), colosseum_cam36.lua (heads + cameras + XD's motion rows; the
--   shot constants: Xd17Cam), xd_r17.lua (the event table by id, the move variants, counts).

local M = {}
M.PATH = "data/generated/xd_r17.lua"
M.VERSION = 1
M.SEQ_TABLE = 0x804100F0
M.MOVE_TABLE, M.MOVE_ROW = 0x8040C5C8, 6
M.EVENT_TABLE = 0x8040DDC0
M.VARIANT_TABLE, M.VARIANT_ROW = 0x8040E048, 10
M.SPECIES_TABLE, M.SPECIES_ROW = 0x8040E1F8, 8
M.SPECIES_RANGES = { [1] = { 1, 0x236 }, [2] = { 0x238, 0x2AB }, [3] = { 0x2AD, 0x338 } }
M.SPECIES_VAR_RANGES = { [1] = { 0x33C, 0x359 }, [3] = { 0x35D, 0x361 } }
M.COUNTS = { moves = -0x7938, events = -0x7920, variants = -0x7918 } -- r13 slots read by 0x801D29A8
-- the lookup's own words: lis r3, 0x8041 / addi r3, r3, -0x2240 (events) and addi r0, r3, -0x3A38 (moves)
M.CHECK = { { 0x801D2B58, 0x3C608041 }, { 0x801D2B60, 0x3863DDC0 }, { 0x801D2B9C, 0x3803C5C8 }, { 0x801D2988, 0x386400F0 } }
M.WZX_FILE, M.PKX_FILE, M.PKX_ROWS, M.PKX_ROW = 0x20, 0x1E, 0x84, 0xD0
M.stats = { seqs = 0, moves = 0, events = 0 }

local byte, floor = string.byte, math.floor
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function s32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end
local function f32(s, o)
  local v = u32(s, o)
  if not v or v == 0 then return 0 end
  local sign = v >= 0x80000000 and -1 or 1
  local e, m = floor(v / 0x800000) % 256, v % 0x800000
  if e == 0 or e == 255 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
M.u16, M.u32, M.f32 = u16, u32, f32

-- ---- the .pkx motion rows (pure) -> Cam36Import.motionRows' shape ------------------------------
-- s = the .pkx file; count = header +0x10. { [k] = { c, w8, t = {[0..15] ticks}, j = {[0..15]}, parts } }
function M.motionRows(s, count)
  if type(s) ~= "string" or #s < M.PKX_ROWS + M.PKX_ROW then return nil end
  count = count or u32(s, 0x10) or 0
  if count < 1 or count > 64 then return nil end
  local rows = {}
  for k = 0, count - 1 do
    local b = M.PKX_ROWS + k * M.PKX_ROW
    if b + M.PKX_ROW > #s then break end
    local r = { c = s32(s, b), w8 = s32(s, b + 8), t = {}, j = {}, parts = {} }
    for i = 0, 15 do
      local sec = f32(s, b + 0x0C + 4 * i)
      r.t[i] = (sec > 0 and sec < 600) and floor(sec * 120 + 0.5) or 0
    end
    for i = 0, 15 do r.j[i] = s32(s, b + 0x4C + 4 * i) end
    local n = u32(s, b + 4) or 0
    for p = 0, math.min(n, 8) - 1 do r.parts[#r.parts + 1] = { u32(s, b + 0x8C + 8 * p), u32(s, b + 0x90 + 8 * p) } end
    rows[k] = r
  end
  return rows
end

-- ---- start.dol's sequence tables (pure over the dol bytes) ---------------------------------------
function M.tables(dol)
  if type(dol) ~= "string" or #dol < 0x100 then return nil, "no dol" end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local function word(a) local o = UL.offsetOf(secs, a); return o and u32(dol, o) end
  for _, c in ipairs(M.CHECK) do
    if word(c[1]) ~= c[2] then return nil, ("the lookup's code differs at 0x%08X"):format(c[1]) end
  end
  local r13 = UL.findR13(dol, secs)
  if not r13 then return nil, "no r13" end
  local n = {}
  for k, off in pairs(M.COUNTS) do n[k] = word(r13 + off) end
  if not (n.moves and n.events and n.variants and n.moves < 2000 and n.events < 2000 and n.variants < 500) then return nil, "counts" end
  local function h(a) local o = UL.offsetOf(secs, a); return o and u16(dol, o) end
  local function b(a) local o = UL.offsetOf(secs, a); return o and byte(dol, o + 1) end
  local function seq(i)
    if not i or i == 0 then return nil end
    local arc, file = word(M.SEQ_TABLE + 8 * i), word(M.SEQ_TABLE + 8 * i + 4)
    if not arc or arc == 0 or not file or file == 0 then return nil end
    return { arc, file }
  end
  local out = { moves = {}, events = {}, variants = {}, species = {}, speciesVar = {}, counts = n }
  for m = 1, n.moves - 1 do
    local a = M.MOVE_TABLE + M.MOVE_ROW * m
    local r = { key = 2000 + m, attack = seq(h(a)), damage = seq(h(a + 2)), third = seq(h(a + 4)) }
    if r.attack or r.damage or r.third then out.moves[m] = r end
  end
  for e = 1, n.events - 1 do
    local p = seq(h(M.EVENT_TABLE + 2 * e))
    if p then out.events[e] = p[1] end
  end
  for i = 0, n.variants - 1 do
    local a = M.VARIANT_TABLE + M.VARIANT_ROW * i
    local var, mv = b(a), h(a + 2)
    if var and var > 0 and mv and mv > 0 then
      local r = {}
      for k = 1, 3 do local p = seq(h(a + 2 + 2 * k)); if p then r[k] = p[1] end end
      if next(r) then out.variants[mv] = out.variants[mv] or {}; out.variants[mv][var] = r end
    end
  end
  local function speciesRows(ranges, into, withVar)
    for kind, rg in pairs(ranges) do
      for i = rg[1], rg[2] - 1 do
        local a = M.SPECIES_TABLE + M.SPECIES_ROW * i
        local var, sp, mv, sq = b(a), h(a + 2), h(a + 4), h(a + 6)
        local p = seq(sq)
        if p and sp and sp > 0 and mv and mv > 0 then
          into[kind] = into[kind] or {}
          into[kind][sp] = into[kind][sp] or {}
          if withVar then
            into[kind][sp][mv] = into[kind][sp][mv] or {}
            into[kind][sp][mv][var] = p[1]
          elseif var == 0 and into[kind][sp][mv] == nil then
            into[kind][sp][mv] = p[1]
          end
        end
      end
    end
  end
  speciesRows(M.SPECIES_RANGES, out.species, false)
  speciesRows(M.SPECIES_VAR_RANGES, out.speciesVar, true)
  return out
end

-- ---- the import ----------------------------------------------------------------------------------
-- the main loop's archives: the .pkx motion rows in XD's layout (Cam36's shape)
function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not archive:match("^pkx_") then return end
  for _, e in ipairs(fs.entries) do
    if e.fileType == M.PKX_FILE then
      local ok, s = pcall(fs.read, fs, e)
      local rows = ok and M.motionRows(s)
      if rows then imp.xd17pkx = imp.xd17pkx or {}; imp.xd17pkx[archive] = rows end
      local okP = pcall(require("src.xd.Xd17Ptcl").collect, imp, fs, e, s, archive)
      if not okP then imp.log[#imp.log + 1] = archive .. ": xd17 particles failed" end
      break
    end
  end
end

-- every wzx_ archive through XdWzxWalk + Xd17Seq (a pass of its own: the main loop skips wzx_,
-- XdImport.SKIP_PREFIX). XD's files are NOT Colosseum's record layout (WzxWalk / Fx2 / Fx4 / Cam36's head
-- read them wrong), so the documents are built here in the Colosseum players' shapes.
function M.wzxPass(imp, disc, onArchive)
  local Fsys = require("src.colosseum.Fsys")
  local S = require("src.xd.Xd17Seq")
  local fx1 = { version = 1, seqs = {}, names = {}, counts = { seqs = 0, recs = 0, banks = 0, images = 0, commands = 0, sounds = 0, errors = 0 }, xd = true }
  local cam = { version = 1, seqs = {}, names = {}, pkx = {}, counts = { seqs = 0, cams = 0, pkx = 0 } }
  local ends = {}
  local n = 0
  for _, f in ipairs(disc.files or {}) do
    local name = f.path:match("([^/]+)%.fsys$")
    if name and name:match("^wzx_") then
      local raw = disc:readFile(f)
      local fs = raw and Fsys.parse(raw, f.path)
      for _, e in ipairs(fs and fs.entries or {}) do
        if e.fileType == M.WZX_FILE then
          local okR, s = pcall(fs.read, fs, e)
          local ok, seq, head, en = false, nil, nil, nil
          if okR and type(s) == "string" then ok, seq, head, en = pcall(S.build, imp, s, name, fx1) end
          if ok and seq then
            fx1.seqs[fs.archiveId], fx1.names[name] = seq, fs.archiveId
            fx1.counts.seqs = fx1.counts.seqs + 1
            fx1.counts.recs = fx1.counts.recs + #seq.recs
            cam.seqs[fs.archiveId], cam.names[name] = head, fs.archiveId
            cam.counts.seqs = cam.counts.seqs + 1
            if head.cam then cam.counts.cams = cam.counts.cams + 1 end
            if en and #en > 0 then ends[fs.archiveId] = en end
            pcall(require("src.xd.Xd18Cmd").collect, imp, s, name, fs.archiveId) -- xd18: the type-4 kinds 5 / 6 / 7 / 9 in Cmd4's doc
          else
            fx1.counts.errors = fx1.counts.errors + 1
            imp.log[#imp.log + 1] = name .. ": xd17 walk " .. tostring(seq)
          end
          break
        end
      end
      n = n + 1
      if onArchive then onArchive(n) end
      raw, fs = nil, nil
      if n % 100 == 0 then collectgarbage("collect") end
    end
  end
  fx1.bankFiles = nil
  return n, fx1, cam, ends
end

function M.finish(imp)
  local Base = require("src.colosseum.ColosseumImport")
  local disc = imp.disc
  if not disc then return nil, "no disc" end
  local okD, dol = pcall(disc.readDol, disc)
  dol = okD and dol or nil
  local n, fx1, cam, ends = M.wzxPass(imp, disc, function(k) if k % 50 == 0 and imp._progress then pcall(imp._progress, imp, 1, 1, "Battle effects " .. k) end end)
  M.stats.seqs = n
  imp:_write(require("src.colosseum.battle.fx.Fx1Import").PATH, "return " .. Base.serialize(fx1) .. "\n")
  local T, why = M.tables(dol)
  if not T then imp.log[#imp.log + 1] = "xd17 tables: " .. tostring(why) end
  -- Fx8: the end markers + XD's species rows (Fx8's shape: species[kind][sp][mv] = archive,
  -- variants[kind][sp][mv][variant] = archive)
  do
    local F8 = require("src.colosseum.battle.fx.Fx8Import")
    local d8 = { version = F8.VERSION, species = {}, variants = {}, ends = ends, counts = { species = 0, variants = 0, ends = 0, seqs = n }, xd = true }
    for _, l in pairs(ends) do d8.counts.ends = d8.counts.ends + #l end
    if T then
      d8.species, d8.variants = T.species, T.speciesVar
      for _, bySp in pairs(T.species) do for _, byMv in pairs(bySp) do for _ in pairs(byMv) do d8.counts.species = d8.counts.species + 1 end end end
    end
    imp:_write(F8.PATH, "return " .. Base.serialize(d8) .. "\n")
  end
  -- round 33's move table shape (battle/Wzx33.data, MoveFx1.forMove)
  do
    local W33 = require("src.colosseum.Wzx33Import")
    local doc = { version = W33.VERSION, moves = T and T.moves or {}, banks = {}, counts = { moves = 0, banks = 0, images = 0 }, xd = true }
    for _ in pairs(doc.moves) do doc.counts.moves = doc.counts.moves + 1 end
    M.stats.moves = doc.counts.moves
    imp:_write(W33.PATH, "return " .. Base.serialize(doc) .. "\n")
  end
  -- Cam36's shape: the heads + cameras, XD's motion rows; the shot constants (Xd17Cam; nil = Cam36 off)
  do
    local C36 = require("src.colosseum.Cam36Import")
    cam.pkx = imp.xd17pkx or {}
    for _ in pairs(cam.pkx) do cam.counts.pkx = cam.counts.pkx + 1 end
    local okK, K, TL = pcall(require("src.xd.Xd17Cam").constants, dol)
    if okK and K then cam.K, cam.timelines = K, TL end
    do local okE, E = pcall(require("src.xd.Xd34EvoCam").constants, dol); if okE and E then cam.evo34 = E end end -- xd34: the sequence camera's box factor + size-class scales (Xd30Evo)
    do local okX, X40 = pcall(require("src.xd.Xd40Cam").constants, dol); if okX and X40 then cam.xd40 = X40 end end -- xd40b7: the code-built shot's constants + zoom timelines (Xd40Cam)
    cam.xd = true
    imp:_write(C36.PATH, "return " .. Base.serialize(cam) .. "\n")
    imp.xd17pkx = nil
  end
  pcall(require("src.xd.Xd17Ptcl").write, imp)
  do local ok18, e18 = pcall(require("src.xd.Xd18Cmd").finish, imp, disc); if not ok18 then imp.log[#imp.log + 1] = "xd18: " .. tostring(e18) end end -- xd18: colosseum_fx4 + the camera shakes
  local doc = { version = M.VERSION, events = T and T.events or {}, variants = T and T.variants or {}, counts = T and T.counts or {}, wzx = n,
    seq = require("src.xd.Xd17Seq").stats }
  for _ in pairs(doc.events) do M.stats.events = M.stats.events + 1 end
  imp:_write(M.PATH, "return " .. Base.serialize(doc) .. "\n")
  if imp.stats then imp.stats.xd17Seqs, imp.stats.xd17Moves, imp.stats.xd17Events = n, M.stats.moves, M.stats.events end
  return doc
end

function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
