-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 51: two small columns the cache did not keep, read from the user's disc at import time (no disc data in
-- the repo).
--   * THE CHARACTER TABLE's HEAD (common_rel, CharTable rows, 0x2C bytes): +0x09 = the model's HEAD JOINT (signed
--     byte, -1 = none; start.dol 0x8018F698 returns it for the look-at natives 65 / 66 / 181 and the talk's look,
--     0x80188FA0 / 0x80188CA0 aim that joint through 0x800EE150 / 0x800EE2C8), +0x1C..+0x28 four floats (-75, 75,
--     -30, 50 on most rows: the head's turn limits, degrees). Keyed by the model's FILE id (the character rows the
--     field's actors carry hold it).
--   * THE MOVE ROWS' +0x0B: the "King's Rock affects this move" byte (0x8022BB84 -> 0x8011BEB4 field 0x12 ->
--     0x8011C880). battle/Held50 reads it.
-- Written: colosseum_round51.lua = { version, heads = { [file] = { j = joint, lim = { yawMin, yawMax, pitchMin,
--   pitchMax } } }, kingsRock = { [move] = true }, counts }

local M = {}
M.PATH = "data/generated/colosseum_round51.lua"
M.VERSION = 1
M.HEAD_BYTE = 0x09
M.MOVE_KINGS_ROCK = 0x0B

local function q3(v) return math.floor((v or 0) * 1000 + 0.5) / 1000 end

function M.build(imp)
  local doc = { version = M.VERSION, heads = {}, kingsRock = {}, counts = { heads = 0, moves = 0, kingsRock = 0 } }
  local rel = imp and imp.commonRel
  if type(rel) ~= "string" then return doc end
  -- the character table (the same rows ColosseumImport._characters reads)
  do
    local T = require("src.colosseum.CharTable")
    local known = {}
    for id in pairs(imp.charFiles or {}) do known[id] = true end
    local okB, base, nrows = pcall(T.find, rel, known)
    if okB and base then
      for id = 0, nrows - 1 do
        local o = base + id * T.STRIDE
        local r = T.row(rel, o)
        if r.file ~= 0 and not doc.heads[r.file] then
          local j = rel:byte(o + M.HEAD_BYTE + 1)
          if j and j >= 128 then j = j - 256 end
          local lk = r.look or {}
          doc.heads[r.file] = { j = j or -1, lim = { q3(lk[1]), q3(lk[2]), q3(lk[3]), q3(lk[4]) } }
          doc.counts.heads = doc.counts.heads + 1
        end
      end
    end
  end
  -- the move rows (ColosseumBattleData.findMoves' table)
  do
    local BD = require("src.colosseum.ColosseumBattleData")
    local okM, moves, info = pcall(BD.findMoves, rel)
    if okM and moves and info then
      for k = 0, info.rows - 1 do
        local o = info.first + k * info.stride
        local v = rel:byte(o + M.MOVE_KINGS_ROCK + 1)
        doc.counts.moves = doc.counts.moves + 1
        if v and v ~= 0 then doc.kingsRock[info.firstMove + k] = true; doc.counts.kingsRock = doc.counts.kingsRock + 1 end
      end
    end
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.round51 = doc.counts.heads end
  return doc
end

local cacheDoc = setmetatable({}, { __mode = "k" })
function M.load(cache)
  if not cache then return nil end
  local d = cacheDoc[cache]
  if d == nil then
    local ok, v = pcall(cache.loadLua, cache, M.PATH)
    d = ok and type(v) == "table" and v or false
    cacheDoc[cache] = d
  end
  return d or nil
end

return M
