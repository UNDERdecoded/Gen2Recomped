-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHERE A ROOM'S TRIGGERS LEAD (round 5): common_rel's interaction table.
--
-- No love.* here. common_rel carries one table of 0x1C-byte rows, one per
-- (room, trigger plane) interaction (FORMATS.md "Interaction points"):
--   +0x00 u8 method: 1 walk into (doors, exits), 2 come near (automatic
--         doors, elevators), 3 press A (signs, shelves, counters), 4 ?
--   +0x01 u8 0   +0x02 u16 ROOM ID   +0x04 u32 trigger id (the .ccd trigger
--         plane's low 16 bits)
--   +0x08 u32 script function: 0x0596xxxx a function of the common script,
--         0x0100xxxx one of the room's own script
--   +0x0C u32 x4 its parameters
-- Common functions seen: 4 WARP (room id, entry point (0-based), sound;
-- room id 0x38E = the world map), 5 open a door (door id), 6 elevator
-- (this lift, target room, target lift, direction), 0x0B show a message
-- (message id), 0x0D / 0x13 / 0x0C others.
--
-- The table is found by its shape (the longest run of such rows), not by
-- an address. ROOM IDS are the game's own numbering, not the archive or
-- REL module numbers, and no table on the disc was found that names them
-- (common_rel and start.dol were searched for every stride / field width).
-- So each room id is MATCHED to a room archive by evidence in the disc's
-- own files:
--   * hard: its walk / come-near triggers exist in the archive's .ccd, its
--     room-script functions exist in the archive's .scd, warps into it
--     name entry points the archive's REL has
--   * +10 for each press-A message id the archive's .msg contains
--   * +5 for each warp whose way back lands next to the trigger it left by
--     (the target entry point within 45 units of the trigger plane)
--   * +1 for each trigger id present, -1 for each trigger plane no row of
--     the id uses, -0.5 for each entry point no warp into the id names
--   * +4 for each warp / lift neighbour matched (last round) to an archive of the
--     same area (the name's prefix: M1_, D2_, ...); +1 when the archive id
--     falls between those of the nearest matched room ids (ties)
-- then assigned greedily by margin, one archive per id, in three rounds. Ids without enough
-- evidence stay unmatched (their links are left out, not guessed).

local L = {}

L.ROW = 0x1C
L.COMMON = 0x0596
L.ROOM_SCRIPT = 0x0100
L.FN_WARP, L.FN_DOOR, L.FN_ELEVATOR, L.FN_MESSAGE = 4, 5, 6, 0x0B
L.WORLD_MAP = 0x38E
L.NEAR = 45
L.ROUNDS = 6 -- matching rounds (each sees the last round's neighbours; round 7: 3 -> 6, the slot-4 evidence needs more)

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return a * 256 + b end

local function rowAt(s, o)
  local m, z = s:byte(o + 1, o + 2)
  local room, trig, sid = u16(s, o + 2), u32(s, o + 4), u32(s, o + 8)
  if not sid then return false end
  if m == 0 and room == 0 and trig == 0 and sid == 0 then return true, nil end
  local hi = math.floor(sid / 65536)
  if z ~= 0 or m > 8 or m == 0 or trig > 255 or room >= 1024 or not (hi == L.COMMON or hi == L.ROOM_SCRIPT) then
    return false
  end
  return true, { method = m, room = room, trig = trig, script = sid, fn = sid % 65536, common = hi == L.COMMON,
    p = { u32(s, o + 12), u32(s, o + 16), u32(s, o + 20), u32(s, o + 24) } }
end

-- The interaction rows: { rows, offset } (empty list if none found).
function L.findTable(s)
  if type(s) ~= "string" then return {}, nil end
  local best, bestN, bestAt = nil, 0, nil
  for r = 0, L.ROW - 4, 4 do
    local run, n, at = {}, 0, nil
    local o = r
    while o + L.ROW <= #s do
      local ok, row = rowAt(s, o)
      if ok then
        if not at then at = o end
        if row then run[#run + 1] = row; n = n + 1 end
      else
        if n > bestN then best, bestN, bestAt = run, n, at end
        run, n, at = {}, 0, nil
      end
      o = o + L.ROW
    end
    if n > bestN then best, bestN, bestAt = run, n, at end
  end
  return best or {}, bestAt
end

local function dist2(a, b) return (a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2 end

-- rows + rooms -> { [room id] = name }.
-- rooms: { { name, entries = { {x,y,z}, ... }, trig = { [id] = {x,y,z} },
--   press = { [id] = true } (round 7: slot-4 press-A planes; optional),
--   msg = { [id] = true }, nf = script function count, aid = the archive's
--   own id (fsys header) } }
-- dbg (optional): filled with each id's ranked candidates
function L.match(rows, rooms, dbg)
  local byRoom, into, nbr = {}, {}, {}
  for _, r in ipairs(rows) do
    local l = byRoom[r.room]
    if not l then l = {}; byRoom[r.room] = l end
    l[#l + 1] = r
    if r.common and r.fn == L.FN_WARP and r.p[1] ~= L.WORLD_MAP then
      local t = into[r.p[1]]
      if not t then t = {}; into[r.p[1]] = t end
      t[#t + 1] = r
    end
    -- neighbours (warps and lifts, both ways) for the area-prefix bonus
    local other = r.common and (r.fn == L.FN_WARP and r.p[1] ~= L.WORLD_MAP and r.p[1]
      or r.fn == L.FN_ELEVATOR and r.p[2]) or nil
    if other and other ~= r.room then
      for _, pair in ipairs({ { r.room, other }, { other, r.room } }) do
        local t = nbr[pair[1]]
        if not t then t = {}; nbr[pair[1]] = t end
        t[#t + 1] = pair[2]
      end
    end
  end
  local prev = {} -- the previous round's matches (neighbour prefixes)
  local aidOf = {}
  for _, room in ipairs(rooms) do aidOf[room.name] = room.aid end
  local function prefix(name) return name and name:match("^([^_]+)_") end
  local function score(rid, room)
    local s = 0
    local used = {}
    for _, r in ipairs(byRoom[rid] or {}) do used[r.trig] = true end
    -- trigger planes no interaction of this id uses
    for id in pairs(room.trig) do if not used[id] then s = s - 1 end end
    -- warp neighbours already matched in the same area (name prefix)
    local pre = prefix(room.name)
    for _, o in ipairs(nbr[rid] or {}) do
      if prev[o] and prefix(prev[o]) == pre then s = s + 4 end
    end
    -- room ids run mostly in the archives' own order: +1 when the archive
    -- id sits between those of the nearest matched ids below and above
    if room.aid then
      local lo, hi
      for o, nm in pairs(prev) do
        local a = aidOf[nm]
        if a and o < rid and (not lo or o > lo[1]) then lo = { o, a } end
        if a and o > rid and (not hi or o < hi[1]) then hi = { o, a } end
      end
      if lo and hi and room.aid > lo[2] and room.aid < hi[2] then s = s + 1 end
    end
    for _, r in ipairs(byRoom[rid] or {}) do
      local has = room.trig[r.trig] ~= nil
      if (r.method == 1 or r.method == 2) and not has then return -1 end
      -- round 7: a press-A row names a slot-4 plane (positive evidence only)
      if r.method == 3 and room.press and room.press[r.trig] then s = s + 2 end
      if not r.common and r.fn >= (room.nf or 0) then return -1 end
      if has then s = s + 1 end
      if r.common and r.fn == L.FN_MESSAGE and room.msg[r.p[1]] then s = s + 10 end
      -- a warp out whose way back lands next to this trigger
      if r.common and r.fn == L.FN_WARP and has then
        for _, back in ipairs(into[rid] or {}) do
          if back.room == r.p[1] then
            local e = room.entries[back.p[2] + 1]
            if e and dist2(e, room.trig[r.trig]) <= L.NEAR * L.NEAR then s = s + 5; break end
          end
        end
      end
    end
    local targeted = {}
    for _, r in ipairs(into[rid] or {}) do
      if r.p[2] + 1 > #room.entries then return -1 end
      targeted[r.p[2] + 1] = true
    end
    -- entry points no warp names (weak: scripts place the player too)
    for i = 1, #room.entries do if not targeted[i] then s = s - 0.5 end end
    return s
  end
  local ids = {}
  local seen = {}
  for rid in pairs(byRoom) do if not seen[rid] then seen[rid] = true; ids[#ids + 1] = rid end end
  for rid in pairs(into) do if not seen[rid] then seen[rid] = true; ids[#ids + 1] = rid end end
  table.sort(ids)
  local map
  for _ = 1, L.ROUNDS do
  local cands = {}
  for _, rid in ipairs(ids) do
    local c = {}
    for _, room in ipairs(rooms) do
      local v = score(rid, room)
      if v > 0 then c[#c + 1] = { v, room.name } end
    end
    table.sort(c, function(a, b) if a[1] ~= b[1] then return a[1] > b[1] end return a[2] < b[2] end)
    cands[rid] = c
    if dbg then dbg[rid] = c end
  end
  local used = {}
  map = {}
  for _ = 1, #ids do
    local pick
    for _, rid in ipairs(ids) do
      if not map[rid] then
        local top, second
        for _, c in ipairs(cands[rid]) do
          if not used[c[2]] then
            if not top then top = c elseif not second then second = c; break end
          end
        end
        if top then
          local margin = top[1] - (second and second[1] or 0)
          if margin > 0 and (not pick or margin > pick.margin or (margin == pick.margin and top[1] > pick.top)) then
            pick = { rid = rid, name = top[2], margin = margin, top = top[1] }
          end
        end
      end
    end
    if not pick then break end
    map[pick.rid], used[pick.name] = pick.name, true
  end
  prev = map
  end
  -- round 8: runs of ids left between two matched ids take the rooms left
  -- between those two rooms' archive ids, in order, when the counts agree
  -- and every pair passes the hard checks (L.fillRuns)
  local function hard(rid, room)
    for _, r in ipairs(byRoom[rid] or {}) do
      if (r.method == 1 or r.method == 2) and room.trig[r.trig] == nil then return false end
      if not r.common and r.fn >= (room.nf or 0) then return false end
    end
    for _, r in ipairs(into[rid] or {}) do if r.p[2] + 1 > #room.entries then return false end end
    return true
  end
  L.filled = L.fillRuns(ids, map, rooms, aidOf, hard)
  return map
end

-- Round 8: fill runs of unmatched ids. ids = the sorted ids with rows, map
-- = id -> room name (changed in place), aidOf = name -> archive id, ok(rid,
-- room) = the hard checks. A run of n unmatched ids between matched ids a
-- and b takes the unmatched rooms (with trigger planes or entry points)
-- whose archive ids lie between those of map[a] and map[b] when there are
-- exactly n of them, in archive order. Returns how many ids it added.
function L.fillRuns(ids, map, rooms, aidOf, ok)
  local used = {}
  for _, nm in pairs(map) do used[nm] = true end
  local added, i = 0, 1
  while i <= #ids do
    if map[ids[i]] then i = i + 1
    else
      local j = i
      while j + 1 <= #ids and not map[ids[j + 1]] do j = j + 1 end
      local lo, hi = ids[i - 1], ids[j + 1]
      local alo, ahi = lo and aidOf[map[lo]], hi and aidOf[map[hi]]
      if alo and ahi and alo < ahi then
        local cand = {}
        for _, room in ipairs(rooms) do
          local real = next(room.trig or {}) ~= nil or #(room.entries or {}) > 0
          if real and not used[room.name] and room.aid and room.aid > alo and room.aid < ahi then cand[#cand + 1] = room end
        end
        table.sort(cand, function(a, b) return a.aid < b.aid end)
        local n = j - i + 1
        if #cand == n then
          local good = true
          for k = 1, n do if not ok(ids[i + k - 1], cand[k]) then good = false; break end end
          if good then
            for k = 1, n do map[ids[i + k - 1]] = cand[k].name; used[cand[k].name] = true end
            added = added + n
          end
        end
      end
      i = j + 1
    end
  end
  return added
end

-- The links of every matched room: { [name] = { { t = trigger id, m =
-- method, k = "warp" | "map" | "message" | "door" | "lift" | "script",
-- to = room name, e = entry point (1-based), msg = id, fn = function } } }
function L.links(rows, map)
  local out = {}
  for _, r in ipairs(rows) do
    local name = map[r.room]
    if name then
      local l = out[name]
      if not l then l = {}; out[name] = l end
      local k = { t = r.trig, m = r.method }
      if r.common and r.fn == L.FN_WARP then
        if r.p[1] == L.WORLD_MAP then k.k = "map"
        else
          k.k, k.to, k.e = "warp", map[r.p[1]] or false, r.p[2] + 1
          k.rid = r.p[1]
        end
      elseif r.common and r.fn == L.FN_MESSAGE then k.k, k.msg = "message", r.p[1]
      elseif r.common and r.fn == L.FN_DOOR then k.k, k.door = "door", r.p[1]
      elseif r.common and r.fn == L.FN_ELEVATOR then
        -- round 6: this lift, the target room, the target lift, the direction
        k.k, k.to = "lift", map[r.p[2]] or false
        k.lift, k.rid, k.toLift, k.dir = r.p[1], r.p[2], r.p[3], r.p[4]
      elseif r.common then k.k, k.fn = "common", r.fn
      else k.k, k.fn = "script", r.fn end
      -- round 23 (cacheVersion 23): a function's four parameters are its locals 1-4 (the
      -- common script's door function reads L1 = the door id; room functions the same)
      if k.k == "common" or k.k == "script" then k.p = { r.p[1], r.p[2], r.p[3], r.p[4] } end
      l[#l + 1] = k
    end
  end
  return out
end

return L
