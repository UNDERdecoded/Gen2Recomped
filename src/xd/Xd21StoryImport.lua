-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 21 (XD-STORY) AT IMPORT: THE TREASURE TABLE (cacheVersion 22). No love.* here.
-- From common_rel (FORMATS.md "Round 21 (XD-STORY): treasures"): the prolog stores the
-- table's address into start.dol's slot 0x804E88F4 (r13 - 0x752C) and its count's into
-- 0x804E88F0; the floor load 0x8011F838 walks the 0x1C-byte rows - Colosseum's box rows
-- byte for byte (Box25Import.boxRow): +0x00 bits 5-7 the model kind (1 the chest
-- `t_box_00` = file 0x2F8, 2 the sparkle `kirari` = 0x2F9, 3 = 0x2FA), bits 2-4 how the
-- content is given (0x80121668: 1 an item with a "found" line, 4 without, 2 money, 3
-- nothing), +0x01 the quantity, +0x02 the angle, +0x04 the room, +0x06 the TAKEN flag,
-- +0x08 a NEEDED flag, +0x0C the content, +0x10 x / y / z.
-- THE SPECIES' EXP YIELD: the species rows (common_rel slot 0x804EA638, 0x124 bytes) +0x04 u16
-- (checked on the disc: 64 / 65 / 66 / 82 / 220 for #1 / 4 / 7 / 25 / 150, Gen 3's yields); the
-- battle data had none (every foe counted 60). THE EV YIELDS: +0x9A 6 x u16 after the base stats (HP, ATTACK,
-- DEFENSE, SP. ATK, SP. DEF, SPEED; checked: #1 SP. ATK 1, #4 SPEED 1, #25 SPEED 2, #133 SP. DEF 1, #150 SP. ATK 3).
-- Written: xd_r21s.lua = { version, boxes = { [i] = row }, count, baseExp = { [species] = n }, evYield = { [species] = { 6 } } }

local X = {}
X.PATH = "data/generated/xd_r21s.lua"
X.SLOT = 0x804E88F4
X.ROW = 0x1C

-- (pure) the rows from common_rel's bytes
function X.boxes(commonRel)
  local out, n = {}, 0
  if type(commonRel) ~= "string" then return out, 0 end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(commonRel)
  if not m then return out, 0 end
  local off, cnt = Rel.table(m, Rel.prologTables(m), X.SLOT)
  if not off or not cnt or cnt <= 0 or cnt > 4096 or off + cnt * X.ROW > #commonRel then return out, 0 end
  local B = require("src.colosseum.Box25Import")
  for i = 0, cnt - 1 do out[i] = B.boxRow(commonRel, off + i * X.ROW); n = n + 1 end
  return out, n
end

X.SPECIES_SLOT, X.SPECIES_ROW = 0x804EA638, 0x124
-- (pure) the species' EXP yields
function X.baseExp(commonRel)
  local out = {}
  if type(commonRel) ~= "string" then return out end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(commonRel)
  if not m then return out end
  local off, cnt = Rel.table(m, Rel.prologTables(m), X.SPECIES_SLOT)
  if not off or not cnt or cnt <= 0 or cnt > 4096 or off + cnt * X.SPECIES_ROW > #commonRel then return out end
  local ev = {}
  for i = 0, cnt - 1 do
    local o = off + i * X.SPECIES_ROW
    local a, b = string.byte(commonRel, o + 5, o + 6)
    if a and b then out[i] = a * 256 + b end
    local y, any = {}, false
    for k = 0, 5 do local c, d = string.byte(commonRel, o + 0x9A + k * 2 + 1, o + 0x9A + k * 2 + 2); y[k + 1] = (c or 0) * 256 + (d or 0); if y[k + 1] > 0 then any = true end end
    if any then ev[i] = y end
  end
  return out, ev
end

function X.finish(imp, commonRel)
  local boxes, n = X.boxes(commonRel)
  local yields, evs = X.baseExp(commonRel)
  local doc = { version = 1, boxes = boxes, count = n, baseExp = yields, evYield = evs }
  imp:_write(X.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.boxes21 = n end
  return doc
end

function X.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

return X
