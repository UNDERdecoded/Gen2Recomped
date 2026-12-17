-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLE GROUNDWORK AT IMPORT (round 11, cacheVersion 10): the move table
-- and the gift POKeMON, read from the user's disc into the cache. Nothing
-- ships and nothing in the port battles with them yet.
--
--   * THE MOVE TABLE (common_rel): 0x38-byte rows by move number. Found by
--     shape: the longest run of u32 values counting up by one at a stride
--     of 0x38 is the name-id column (+0x20; name id = the common text's
--     2000 + move on the USA disc); a row starts 0x20 before it and its u16
--     at +0x1C repeats the row's number (checked). Columns read (checked on
--     the starters' eight moves against their Gen 3 values): +0x00 u8
--     priority, +0x01 u8 PP, +0x02 u8 type (Gen 3 order: 0 NORMAL .. 17
--     DARK, 9 the "???" type), +0x03 u8 target, +0x04 u8 accuracy, +0x05 u8
--     the effect's chance, +0x06 u8 contact, +0x17 u8 power, +0x1B u8 the
--     effect (Gen 3 effect numbers), +0x20 u32 name id, +0x2C u32 a second
--     text id (the description: **unverified**); the rest **unknown**.
--   * THE GIFTS (start.dol): native 217 (k) is a switch over six functions,
--     one per gift; each builds its POKeMON like the new game's two (a
--     constructor call li r4,species / li r5,level; up to four move calls
--     li r4,slot / li r5,move; field calls li r5,field / li r7,value).
--     Gifts 1 / 2 ARE the new game's two (ColosseumParty's "starters": the
--     story gives them through native 217); 3-6 have no move calls (their
--     level-up moves: **not read**). Found by shape: every constructor call
--     site of the starters' constructor; k = the order of the six calls in
--     the function that calls them all (the switch's case blocks lie in k
--     order: read in round 11).
--
-- PATH: { moves = { [move] = { pri, pp, type, target, acc, chance, contact,
--           power, effect, name, desc } }, moveTable = { first, stride },
--         gifts = { [k] = { species, level, moves = {..} or nil, sets = { [field] = value } } } }

local B = {}

B.PATH = "data/generated/colosseum_battle.lua"
B.MOVE_ROW, B.MOVE_NAME = 0x38, 0x20
B.MAX_SPECIES, B.MAX_MOVE = 412, 400

local byte, floor = string.byte, math.floor
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end

-- ---- moves --------------------------------------------------------------------------
function B.findMoves(rel)
  if type(rel) ~= "string" then return nil end
  -- every run of 100+ (another table counts up at this stride too): the one
  -- whose rows carry their own number at +0x1C
  local stride = B.MOVE_ROW
  local first, run, row0, idx0
  local n = floor(#rel / 4)
  local k = stride / 4
  for ph = 0, k - 1 do
    local i, cnt, start = ph, 0, ph
    while i + k < n and not first do
      local v, w = u32(rel, i * 4), u32(rel, (i + k) * 4)
      if v > 0 and v < 0x10000 and w == v + 1 then
        if cnt == 0 then start = i end
        cnt = cnt + 1
      else
        if cnt >= 100 then
          local r0 = start * 4 - B.MOVE_NAME
          local a, b = r0 >= 0 and u16(rel, r0 + 0x1C), r0 >= 0 and u16(rel, r0 + stride + 0x1C)
          if a and b and b == a + 1 and a <= B.MAX_MOVE then first, run, row0, idx0 = start * 4, cnt + 1, r0, a end
        end
        cnt = 0
      end
      i = i + k
    end
    if first then break end
  end
  if not first then return nil end
  local moves, checked = {}, 0
  for k = 0, run - 1 do
    local o = row0 + k * stride
    local idx = u16(rel, o + 0x1C)
    if idx == idx0 + k then checked = checked + 1 end
    local p, pp, ty, tg, acc, ch, ct = byte(rel, o + 1, o + 7)
    moves[idx0 + k] = { pri = p >= 128 and p - 256 or p, pp = pp, type = ty, target = tg, acc = acc, chance = ch, contact = ct,
      power = byte(rel, o + 0x18), effect = byte(rel, o + 0x1C), name = u32(rel, o + 0x20), desc = u32(rel, o + 0x2C) }
  end
  if checked < run * 0.9 then return nil end
  return moves, { first = row0, stride = stride, rows = run, firstMove = idx0 }
end

-- ---- gifts --------------------------------------------------------------------------
local function li(w, r)
  if not w or floor(w / 65536) ~= 0x3800 + r * 32 then return nil end
  local v = w % 65536
  return v < 0x8000 and v or v - 0x10000
end
local function blTarget(w, o)
  if not w or floor(w / 0x4000000) ~= 18 or w % 4 ~= 1 then return nil end
  local d = w % 0x4000000 - 1
  if d >= 0x2000000 then d = d - 0x4000000 end
  return o + d
end

-- every gift function: { at = its start offset, species, level, moves, sets }
function B.findGifts(dol)
  if type(dol) ~= "string" then return {} end
  local P = require("src.colosseum.ColosseumParty")
  local st = P.findStarters(dol)
  if #st == 0 then return {} end
  local n = floor(#dol / 4)
  local W = {}
  for i = 0, n - 1 do W[i] = u32(dol, i * 4) end
  -- the starters' constructor and move setter
  local ctor = blTarget(W[st[1].at / 4 + 2], st[1].at + 8)
  local setMove = blTarget(W[st[1].at / 4 + 6], st[1].at + 24)
  if not ctor then return {} end
  local gifts = {}
  for i = 0, n - 3 do
    local sp, lv = li(W[i], 4), li(W[i + 1], 5)
    if sp and lv and sp >= 1 and sp <= B.MAX_SPECIES and lv >= 1 and lv <= 100 and blTarget(W[i + 2], (i + 2) * 4) == ctor then
      -- the function's start (stwu r1,-x(r1)), then its calls up to blr
      local s = i
      while s > 0 and floor(W[s] / 65536) ~= 0x9421 and i - s < 64 do s = s - 1 end
      local g = { at = s * 4, species = sp, level = lv, sets = {} }
      local regs = {}
      for j = i + 3, math.min(n - 1, i + 120) do
        local w = W[j]
        if w == 0x4E800020 then break end
        for r = 4, 7 do local v = li(w, r); if v then regs[r] = v end end
        local t = blTarget(w, j * 4)
        if t then
          if t == setMove and regs[4] and regs[5] then
            g.moves = g.moves or {}
            g.moves[regs[4] + 1] = regs[5]
          elseif regs[5] and regs[7] then
            g.calls = g.calls or {}
            g.calls[#g.calls + 1] = { t, regs[5], regs[7] }
          end
          regs = {}
        end
      end
      gifts[#gifts + 1] = g
    end
  end
  -- the field setter: the call target most gifts pass (field, value) to
  local seen = {}
  for _, g in ipairs(gifts) do
    local once = {}
    for _, c in ipairs(g.calls or {}) do if not once[c[1]] then once[c[1]] = true; seen[c[1]] = (seen[c[1]] or 0) + 1 end end
  end
  local setter, sc = nil, 0
  for t, c in pairs(seen) do if c > sc then setter, sc = t, c end end
  for _, g in ipairs(gifts) do
    for _, c in ipairs(g.calls or {}) do if c[1] == setter and c[2] >= 0 then g.sets[c[2]] = c[3] end end
    g.calls = nil
  end
  -- k: the order of the calls in the function that calls (nearly) all of them
  local byAt = {}
  for _, g in ipairs(gifts) do byAt[g.at] = g end
  local callers = {}
  for j = 0, n - 1 do
    local t = blTarget(W[j], j * 4)
    if t and byAt[t] then
      local s = j
      while s > 0 and floor(W[s] / 65536) ~= 0x9421 and j - s < 400 do s = s - 1 end
      local c = callers[s] or {}
      callers[s] = c
      c[#c + 1] = byAt[t]
    end
  end
  local best
  for _, c in pairs(callers) do if not best or #c > #best then best = c end end
  if best and #best >= math.min(4, #gifts) then return best end
  return gifts
end

function B.build(dol, rel)
  local moves, info = B.findMoves(rel)
  local gifts = {}
  for k, g in ipairs(B.findGifts(dol)) do gifts[k] = { species = g.species, level = g.level, moves = g.moves, sets = g.sets } end
  return { version = 1, moves = moves or {}, moveTable = info, gifts = gifts }
end

function B.write(imp, dol, rel)
  local doc = B.build(dol, rel)
  imp:_write(B.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  local n = 0
  for _ in pairs(doc.moves) do n = n + 1 end
  imp.stats.moveRows, imp.stats.gifts = n, #doc.gifts
  return doc
end

return B
