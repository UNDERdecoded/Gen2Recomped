-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A WON BATTLE SETS ITS FLAG (story round 77, start.dol 0x8020DAD0; the table: BattleWin77Import, cache 76).
-- After a won battle the game takes the battle row's side-1 trainer, that trainer's name id, and sets the flag the
-- battle-win table gives that name (606 rows, flags 2910-3585 on the USA disc). FieldBattle18 calls M.onWon(f, id)
-- for every won field battle (one story77 line). The port did not set these flags before cache 76.
-- No game data here.

local M = {}
M.ON = true
M.stats = { won = 0, set = 0, noRow = 0, noDoc = 0, last = nil }

function M.doc(f)
  if not (f and f.cache) then return nil end
  if f._bw77 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.BattleWin77Import").PATH)
    f._bw77 = ok and type(v) == "table" and v or false
  end
  return f._bw77 or nil
end

-- pure: the flag a won battle sets (battle row with sides = { trainer ids }, the doc) or nil
function M.flagFor(row, doc)
  if not (row and row.sides and doc and doc.win and doc.names) then return nil end
  local trainer = row.sides[2]
  local name = trainer and doc.names[trainer]
  return name and doc.win[name] or nil, trainer, name
end

function M.onWon(f, battleId, flags)
  if not M.ON then return nil end
  M.stats.won = M.stats.won + 1
  local doc = M.doc(f)
  if not doc then M.stats.noDoc = M.stats.noDoc + 1; return nil end
  local okB, BA = pcall(require, "src.colosseum.battle.BattleApp")
  local d = okB and BA.data and BA.data(f)
  local row = d and d.b18 and d.b18.battles and d.b18.battles[battleId]
  local flag, trainer, name = M.flagFor(row, doc)
  M.stats.last = { battle = battleId, trainer = trainer, name = name, flag = flag }
  if not flag then M.stats.noRow = M.stats.noRow + 1; return nil end
  if flags and flags.set then flags:set(flag, 1); M.stats.set = M.stats.set + 1 end
  return flag
end

return M
