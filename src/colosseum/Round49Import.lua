-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 49: THE REST OF THE BATTLE'S PRESENTATION STEP (start.dol USA 0x8020C15C / LOAD 0x8020C840), read
-- after round 48. No disc data in the repo: everything below is read from the user's disc at import time.
--   * the trainer's OWN entrance sequence: trainer accessor kind 7 (0x801FB310 -> 0x801FCBF0) = the trainer
--     row's +0x0C (u32, a kind-4 event number); 0 -> 0x5F (wzx_intro_zako). Played with line 0x766D when the
--     battle kind row's +0x17 is set (after the music).
--   * the trainer's pre-battle line: accessor kind 8 index 0 (0x801FCBBC) = trainer +0x24 (already imported by
--     BattleImport as trainers[t].t[1]); when non-zero, sequence 0x5F plays with it.
--   * the battle music's third case (0x8020DD80): no battle-row song and no field +0x0C -> for the sides' trainer
--     slots 0..3 (battle row +0x18 + 8k): the trainer's CLASS (accessor kind 4 = trainer +0x02) -> the class row
--     (r13 - 0x7904, 0x0C-byte rows, 0x801FBD58) +0x08 song; the first non-zero; else song 1.
-- Written: colosseum_round49.lua = { version, zako = archive of 0x5F, zakoNum = 0x5F,
--   trainerSeq = { [trainer] = archive }, trainerSeqNum = { [trainer] = n }, trainerClass = { [trainer] = class },
--   classSong = { [class] = song }, evYield = { [species] = { hp, atk, def, spa, spd, spe } }, counts }
--   * the species' EV YIELDS (common_rel species rows, name column + 0x78, 6 x u16) - see battle/Ev49.

local M = {}
M.PATH = "data/generated/colosseum_round49.lua"
M.VERSION = 1
M.ZAKO = 0x5F
M.CLASS_SLOT, M.CLASS_ROW = -0x7904, 0x0C
M.EV_FROM_NAME = 0x78 -- the EV yields from the species row's name column (base stats at +0x6C, yields 12 bytes on)

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

function M.build(imp)
  local doc = { version = M.VERSION, trainerSeq = {}, trainerSeqNum = {}, trainerClass = {}, classSong = {},
    counts = { seqs = 0, classes = 0, trainers = 0 } }
  local rel = imp.commonRel
  local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
  if not (okD and type(dol) == "string" and type(rel) == "string") then return doc end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local R48 = require("src.colosseum.Round48Import")
  local Rel = require("src.colosseum.RelModule")
  local B = require("src.colosseum.BattleImport")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  local s = m and m.raw
  if not (tabs and s) then return doc end
  doc.zakoNum = M.ZAKO
  doc.zako = R48.archiveOf(dol, secs, M.ZAKO) or false
  local R13 = B.SLOT.battles + 0x78CC
  local to, tn = Rel.table(m, tabs, B.SLOT.trainers)
  if to and tn and tn > 0 and tn < 20000 and to + tn * B.ROW.trainers <= #s then
    for t = 0, tn - 1 do
      local o = to + t * B.ROW.trainers
      doc.trainerClass[t] = u16(s, o + 2)
      local v = u32(s, o + 0x0C)
      if v and v > 0 then
        doc.trainerSeqNum[t] = v
        doc.trainerSeq[t] = R48.archiveOf(dol, secs, v) or false
        doc.counts.seqs = doc.counts.seqs + 1
      end
    end
    doc.counts.trainers = tn
  end
  -- the species' EV yields: 6 x u16 (HP, ATTACK, DEFENSE, SP. ATK, SP. DEF, SPEED) at the species row's name
  -- column + 0x78 (ColosseumParty's species table; checked on 12 species against their known yields)
  do
    local P = require("src.colosseum.ColosseumParty")
    local okS, sp, info = pcall(P.findSpecies, rel)
    if okS and sp and info then
      doc.evYield = {}
      for idx in pairs(sp) do
        local o = info.first + (idx - 1) * info.stride + M.EV_FROM_NAME
        local e, any = {}, false
        for k = 0, 5 do e[k + 1] = u16(rel, o + 2 * k) or 0; if e[k + 1] > 0 then any = true end end
        if any then doc.evYield[idx] = e end
      end
      doc.counts.evYields = 0
      for _ in pairs(doc.evYield) do doc.counts.evYields = doc.counts.evYields + 1 end
    end
  end
  local co, cn = Rel.table(m, tabs, R13 + M.CLASS_SLOT)
  if co and cn and cn > 0 and cn < 1000 and co + cn * M.CLASS_ROW <= #s then
    for c = 0, cn - 1 do
      local v = u32(s, co + c * M.CLASS_ROW + 8)
      if v and v > 0 then doc.classSong[c] = v end
    end
    doc.counts.classes = cn
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.round49 = doc.counts.seqs end
  return doc
end

function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

-- the battle's song (0x8020DD80): row song, field song, then the slots' trainer class songs, else 1 (pure)
function M.songFor(row, fieldSong, d49)
  if row and (row.raw0c or 0) > 0 then return row.raw0c end
  if (fieldSong or 0) > 0 then return fieldSong end
  if d49 and row and row.sides then
    for k = 1, 4 do
      local t = row.sides[k]
      local c = t and t > 0 and d49.trainerClass and d49.trainerClass[t]
      local sg = c and d49.classSong and d49.classSong[c]
      if sg and sg > 0 then return sg end
    end
  end
  return 1
end

return M
