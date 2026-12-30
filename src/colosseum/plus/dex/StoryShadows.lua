-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- dexw1: WHERE THE ORIGINAL STORY'S SHADOW POKeMON ARE FOUGHT, for the Strategy Memo's AREA page (plus/dex/DexArea).
-- Nothing is stored: the player's own room scripts (their import) are read once, a few a frame, for the two battle calls
-- (natives 102 / 152: field/FieldBattle18) with a constant battle number -> battle -> room. The trainer's name comes from
-- field/SnagList1.trainerOf, as on the Snag List. A battle started with a number the scan cannot see (the tower's last
-- rounds, the deep arena) falls back to the area it belongs to (M.AREA, the port's own room names).
--   local job = S.job(f)          one per field, kept on it
--   S.step(job, seconds) -> done  call once a frame while a page waits for it
--   S.find(f, job, species) -> { { id, cls, name, lv, rooms = { first, later ... } } }

local S = {}
S.NATIVES = { [102] = true, [152] = true }
-- Shadow row -> a room of the area it is fought in, for the battles the scripts start from a table
S.AREA = { [39] = "D4_out", [40] = "D4_out", [41] = "D4_out", [42] = "D4_out", [43] = "D4_out", [44] = "D4_out", [57] = "M4_out" }
S.stats = { scripts = 0, battles = 0, ms = 0 }

-- pure: the battle numbers a script starts -> { [battle] = true }
function S.battles(bytes, SC)
  local out = {}
  if not (bytes:find("\8\2\0\0\0\102", 1, true) or bytes:find("\8\2\0\0\0\152", 1, true)) then return out end
  local h = SC.parse(bytes)
  if not h then return out end
  for fn = 0, h.count - 1 do
    local ok, calls = pcall(SC.calls, bytes, h, fn)
    for _, k in ipairs(ok and calls or {}) do
      if S.NATIVES[k.native] then
        local a = k.args and k.args[1]
        if type(a) == "table" then a = a.value end
        if type(a) == "number" then out[a] = true end
      end
    end
  end
  return out
end

function S.job(f)
  if f._dexw1job then return f._dexw1job end
  local job = { f = f, i = 0, rooms = {}, byBattle = {}, seen = {} }
  for _, r in ipairs(f.rooms or {}) do
    local p = r.field and r.field.script
    if p and r.name == r.archive and not tostring(r.name):find("^plus:") and not job.seen[p] then job.seen[p] = true; job.rooms[#job.rooms + 1] = { r.name, p } end
  end
  f._dexw1job = job
  return job
end

function S.step(job, budget)
  if job.done then return true end
  local SC = require("src.colosseum.ScriptCode")
  local clock = (love and love.timer and love.timer.getTime) or os.clock
  local t0 = clock()
  repeat
    job.i = job.i + 1
    local r = job.rooms[job.i]
    if not r then job.done = true; break end
    pcall(function()
      local bytes = job.f.cache:read(r[2])
      if type(bytes) ~= "string" then return end
      S.stats.scripts = S.stats.scripts + 1
      for b in pairs(S.battles(bytes, SC)) do
        local l = job.byBattle[b] or {}
        job.byBattle[b] = l
        l[#l + 1] = r[1]
        S.stats.battles = S.stats.battles + 1
      end
    end)
  until clock() - t0 > (budget or 0.004)
  S.stats.ms = S.stats.ms + (clock() - t0) * 1000
  return job.done or false
end

-- "M2_cave_1F_2" -> "M2" (one line per area: the same town twice says nothing new)
local function area(room) return room:match("^(%u+%d+)_") or room end

-- pure over the tables: the rooms of Shadow row sid held by trainers tids -> { room, ... } in battle order, one per area
function S.rooms(T, monShadow, sid, byBattle)
  local bids, out, seen = {}, {}, {}
  for bid in pairs(byBattle) do if T.battles and T.battles[bid] then bids[#bids + 1] = bid end end
  table.sort(bids)
  local first -- the battle with the row at the lowest level comes first (a rematch / a test team is stronger)
  local hits = {}
  for _, bid in ipairs(bids) do
    for k = 2, #(T.battles[bid].sides or {}) do
      local tr = T.trainers and T.trainers[T.battles[bid].sides[k]]
      if type(tr) == "table" and tr.first then
        for j = 0, 5 do
          if monShadow[tr.first + j] == sid then
            local mon = T.mons and T.mons[tr.first + j]
            hits[#hits + 1] = { bid = bid, lv = mon and mon.lv or 0 }
            if not first or (mon and mon.lv or 0) < first then first = mon and mon.lv or 0 end
          end
        end
      end
    end
  end
  for _, h in ipairs(hits) do
    if h.lv == first then
      for _, room in ipairs(byBattle[h.bid]) do
        if not seen[area(room)] then seen[area(room)] = true; out[#out + 1] = room end
      end
    end
  end
  return out, first
end

function S.find(f, job, species)
  local out = {}
  pcall(function()
    local d19 = require("src.colosseum.battle.Battle19").data(f)
    local d = require("src.colosseum.battle.BattleApp").data(f)
    local T = d and d.tables
    local SL = require("src.colosseum.field.SnagList1")
    local ids = {}
    for id, r in pairs(d19 and d19.shadow or {}) do if type(r) == "table" and not r.plus and r.species == species then ids[#ids + 1] = id end end
    table.sort(ids)
    for _, id in ipairs(ids) do
      local tr = SL.trainerOf(f, id) or {}
      local rooms, lv = {}, nil
      if T and d19.monShadow then rooms, lv = S.rooms(T, d19.monShadow, id, job.byBattle) end
      if #rooms == 0 and S.AREA[id] then rooms = { S.AREA[id] } end
      out[#out + 1] = { id = id, cls = tr.cls, name = tr.name, lv = lv, rooms = rooms }
    end
  end)
  return out
end

return S
