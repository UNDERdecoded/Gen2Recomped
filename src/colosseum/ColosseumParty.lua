-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE NEW GAME'S PARTY AND THE SPECIES TABLE, AT IMPORT (round 9,
-- cacheVersion 8). Written to the user's cache (PATH), nothing ships.
--
--   * THE STARTERS are made by code in the main executable: a function
--     that builds one POKeMON calls a constructor with (species, level) in
--     r4 / r5 (li r4,S; li r5,L; bl) then sets its four moves one call each
--     (addi r3,r1,x; li r4,slot; li r5,move; bl), slots 0..3. findStarters
--     scans the DOL's words for that shape (species 1..412, level 1..100):
--     on the USA disc it finds two functions, the two POKeMON the story
--     starts with.
--   * THE SPECIES TABLE (common_rel): 0x11C-byte rows, one per species
--     index; a u32 column is the species' name id in the common text
--     (counting up by one per row: found as the longest such run at a row
--     size of 0x100 bytes or more), the six base stats are u16 at +0x6C
--     from that column (HP, ATTACK, DEFENSE, SP. ATK, SP. DEF, SPEED).
--
-- PATH: { starters = { { species, level, moves = {4} }, ... },
--         species = { [index] = { n = name id, b = { 6 base stats } } } }

local P = {}

P.PATH = "data/generated/colosseum_party.lua"
P.MAX_SPECIES = 412
P.STATS_FROM_NAME = 0x6C

local floor, byte = math.floor, string.byte

local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); return a * 256 + b end

-- "li rD, imm" (addi rD, 0, imm) with a small positive immediate -> imm or nil
local function li(w, r)
  if floor(w / 65536) ~= 0x3800 + r * 32 then return nil end
  local v = w % 65536
  return v < 0x8000 and v or nil
end
local function isBl(w) return floor(w / 0x4000000) == 18 and w % 2 == 1 end

function P.findStarters(dol)
  local out = {}
  if type(dol) ~= "string" then return out end
  local n = floor(#dol / 4)
  local W = {}
  for i = 0, n - 1 do W[i] = u32(dol, i * 4) end
  for i = 0, n - 20 do
    local sp = li(W[i], 4)
    if sp and sp >= 1 and sp <= P.MAX_SPECIES then
      local lv = li(W[i + 1], 5)
      if lv and lv >= 1 and lv <= 100 and isBl(W[i + 2]) then
        local moves, j = {}, i + 3
        for slot = 0, 3 do
          if floor(W[j] / 65536) == 0x3861 and li(W[j + 1], 4) == slot and li(W[j + 2], 5) and isBl(W[j + 3]) then
            moves[#moves + 1] = li(W[j + 2], 5)
            j = j + 4
          else break end
        end
        if #moves == 4 then out[#out + 1] = { species = sp, level = lv, moves = moves, at = i * 4 } end
      end
    end
  end
  return out
end

-- the longest run of u32 values counting up by one at a stride >= minStride:
-- start offset, stride, run length
function P.longestRun(s, minStride, maxStride)
  local n = floor(#s / 4)
  local V = {}
  for i = 0, n - 1 do V[i] = u32(s, i * 4) end
  local best, bo, bs = 0, nil, nil
  for k = floor(minStride / 4), floor(maxStride / 4) do
    for ph = 0, k - 1 do
      local run, start = 0, ph
      local i = ph
      while i + k < n do
        local v = V[i]
        if v > 0 and v < 0x10000 and V[i + k] == v + 1 then
          if run == 0 then start = i end
          run = run + 1
          if run > best then best, bo, bs = run, start, k end
        else run = 0 end
        i = i + k
      end
    end
  end
  if not bo then return nil end
  return bo * 4, bs * 4, best + 1
end

function P.findSpecies(rel)
  if type(rel) ~= "string" then return nil end
  local first, stride, run = P.longestRun(rel, 0x100, 0x200)
  if not first or run < 100 then return nil end
  local base = u32(rel, first) -- the name id of the run's first row
  local species = {}
  -- the row of species index 1 is the run's first row when its id is the run's base
  local row1 = first
  for idx = 1, P.MAX_SPECIES do
    local o = row1 + (idx - 1) * stride
    if o + P.STATS_FROM_NAME + 12 > #rel then break end
    local nid = u32(rel, o)
    local b = {}
    for k = 0, 5 do b[k + 1] = u16(rel, o + P.STATS_FROM_NAME + k * 2) end
    if nid > 0 and nid < 0x10000 then species[idx] = { n = nid, b = b } end
  end
  return species, { first = first, stride = stride, run = run, base = base }
end

function P.build(dol, rel)
  local starters = P.findStarters(dol)
  local species, info = P.findSpecies(rel)
  return { version = 1, starters = starters, species = species or {}, table = info }
end

function P.write(imp, dol, rel)
  local doc = P.build(dol, rel)
  imp:_write(P.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  local n = 0
  for _ in pairs(doc.species) do n = n + 1 end
  imp.stats.starters, imp.stats.speciesRows = #doc.starters, n
  return doc
end

-- Gen 3 stats (the battle engine's rules): HP and the other five at a level
-- with IVs / EVs / nature neutral. iv defaults to 15 (UNVERIFIED for the
-- story's POKeMON: their IVs are not read yet).
function P.stats(b, level, iv, ev)
  iv, ev = iv or 15, ev or 0
  local out = { floor((2 * b[1] + iv + floor(ev / 4)) * level / 100) + level + 10 }
  for k = 2, 6 do out[k] = floor((2 * b[k] + iv + floor(ev / 4)) * level / 100) + 5 end
  return out
end

return P
