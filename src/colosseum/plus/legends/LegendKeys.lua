-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 5 (user 2026-12-17: "The LEGENDARY AREAS should be LOCKED behind KEYS received via NEW MAIN
-- QUESTS"). COLOSSEUM_PLUS.md 8 (common rules: keys).
--
-- THE KEY PATTERN, for every legendary quest (LQ01-LQ03 now, the later 15 the same way). The LEGENDARY quest's file
-- declares its key:
--
--   legendKey = {
--     item  = "weather_pass",           -- the key item's key: text items.<item>_name / items.<item>_desc (KEY ITEMS)
--     row   = 0x7E31,                   -- its + item row: 0x7E30 + the LQ number (0x7E31 .. 0x7E42 reserved for LQ01-18)
--     quest = "lq01k",                  -- the KEY QUEST (its own MAIN quest file) - it sets <quest>.key when it gives it
--     keep  = { "lq01.hollow", ... },   -- MIGRATION: any of these + flags set = the save was already through the gate
--                                       -- (an older save that started / finished the legendary): it keeps access
--     locks = { { room, door = id } | { room, obstacle = id } | { room, trigger = id } },  -- the area's entrances:
--                                       -- the HAVE condition is ANDed into their `when` (overlay or room lists)
--   }
--   + the quest's roadMark (legends/LegendRoad): its `open` gets the HAVE condition too (the road gate stays shut).
--
-- HAVE = { any = { { flag = "<quest>.key" }, { flag = keep[1] }, ... } } - pure flags, so every gate / door / journal
-- line agrees without a migration step. On top of that, a save that matches `keep` but never ran the key quest is
-- MIGRATED once (M.migrate, from LegendField.tick): <quest>.key set, the key quest marked done (so the journal does
-- not offer a quest the player no longer needs) and the item shows in the bag.
--
-- The key ITEM rows: plus/items/PlusItems' way (DesertStorm's DUST GOGGLES did it first): rows added to PI.ROWS /
-- PI.BY_KEY, owned = HAVE (PI.has wrapped), lent to the KEY ITEMS pocket while the bag is open, never in the slot's
-- bag data (vanilla saves never see them; Items51 refuses to let them be held).
--
-- Content side: LegendKeys.apply(c) runs from LegendRoad.apply (before the road marks are joined), so PlusContent
-- needs no new hook line. Also `roadAdds` (a key quest's people / type puzzles / triggers on a ROAD room, in road
-- units, joined at load the same way; obstacles are stood on the land by LegendField.roadPieces).
-- Original code, no disc data.

local M = {}
M.ROW_BASE = 0x7E30
M.stats = { applied = 0, locks = 0, roadMarks = 0, adds = 0, migrated = 0, installed = 0 }
M.keys = {}   -- item key -> { item, row, quest, flag, keep, lq }

local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end

-- ---- pure ------------------------------------------------------------------------------------------------------
function M.flagOf(K) return tostring(K.quest) .. ".key" end

function M.have(K)
  local l = { { flag = M.flagOf(K) } }
  for _, f in ipairs(K.keep or {}) do l[#l + 1] = { flag = f } end
  return { any = l }
end

-- the gate AND the key
function M.both(cond, K)
  if cond == nil then return M.have(K) end
  return { all = { copy(cond), M.have(K) } }
end

-- owned: the key quest's flag, or a migrated save (any keep flag)
function M.owned(store, K)
  if not (store and K) then return false end
  local okF, v = pcall(store.flag, store, M.flagOf(K))
  if okF and v then return true end
  for _, f in ipairs(K.keep or {}) do
    local ok, w = pcall(store.flag, store, f)
    if ok and w then return true end
  end
  return false
end

-- was this save already through the gate (keep flags) without the key quest?
function M.needsMigration(store, K)
  if not (store and K) then return false end
  local ok, v = pcall(store.flag, store, M.flagOf(K))
  if ok and v then return false end
  for _, f in ipairs(K.keep or {}) do
    local okK, w = pcall(store.flag, store, f)
    if okK and w then return true end
  end
  return false
end

local function find(list, id)
  for i, e in ipairs(list or {}) do if e.id == id then return i, e end end
end

-- the keys of the content (legendary quests with a legendKey), sorted by quest id
function M.collect(c)
  local out = {}
  local ids = {}
  for id, q in pairs(c and c.quests or {}) do if type(q.legendKey) == "table" then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local q = c.quests[id]
    local K = copy(q.legendKey)
    K.lq = id
    K.flag = M.flagOf(K)
    out[#out + 1] = K
  end
  return out
end

-- one lock: the HAVE condition into an entrance's `when` (an overlay's or a + room's list)
function M.lock(c, K, lk)
  if lk.ocean then -- kyogre12: a sea area's lock wall (ocean/OceanField `ocean.locks`: a rect that stands until `open` holds)
    local room = c.rooms and c.rooms[lk.room]
    local _, e = find(room and room.ocean and room.ocean.locks, lk.ocean)
    if not e then return false, ("ocean lock %s not in %s"):format(tostring(lk.ocean), tostring(lk.room)) end
    if e._legendKey == K.lq then return true, "already" end
    e._legendKey = K.lq
    e.open = M.both(e.open, K)
    return true
  end
  local kinds = lk.door and "doors" or (lk.obstacle and "obstacles" or (lk.trigger and "triggers" or nil))
  local id = lk.door or lk.obstacle or lk.trigger
  if not (kinds and id) then return false, "no entrance id" end
  for hi = 1, 2 do
    local h = (hi == 1) and (c.overlays and c.overlays[lk.room]) or (c.rooms and c.rooms[lk.room])
    local _, e = find(h and h[kinds], id)
    if e then
      if e._legendKey == K.lq then return true, "already" end
      e._legendKey = K.lq
      e.when = M.both(e.when, K)
      return true
    end
  end
  return false, ("%s %s not in %s"):format(kinds, tostring(id), tostring(lk.room))
end

-- a key quest's ROAD additions (people, type puzzles, triggers in road units) onto its road room
function M.roadAdd(c, q)
  local ad = q.roadAdds
  if type(ad) ~= "table" then return false, "no adds" end
  local road = c.rooms and c.rooms[ad.room]
  if not road then return false, "road room " .. tostring(ad.room) .. " not loaded" end
  if road._legendAdds and road._legendAdds[q.id] then return true, "already" end
  road._legendAdds = road._legendAdds or {}
  road._legendAdds[q.id] = true
  for _, l in ipairs({ "npcs", "obstacles", "triggers", "props", "legendSkins" }) do -- (legendSkins: LegendField dresses a puzzle in a library piece)
    for _, e in ipairs(type(ad[l]) == "table" and ad[l] or {}) do
      road[l] = road[l] or {}
      if not find(road[l], e.id) then
        local x = copy(e)
        if l == "obstacles" then x._legendMark = q.id end -- stood on the land (LegendField.roadPieces)
        if l == "triggers" then x.y = x.y or 0; x.h = x.h or 4000 end
        road[l][#road[l] + 1] = x
      end
    end
  end
  return true
end

-- legends13: `roomAdds = { { room, doors?, npcs?, obstacles?, triggers?, props?, entries? }, ... }` - a quest's additions
-- on OTHER + rooms (I8's bulkhead door in the Rustgate adit), no edit to their files. `entries = { { key, at = { x, y, z, f },
-- backDoor = { room, door } } }`: appended once per key; the far room's way-back door gets its number.
function M.roomAdd(c, q, ad)
  local room = c.rooms and c.rooms[ad.room]
  if not room then return false, "room " .. tostring(ad.room) .. " not loaded" end
  room._legendRoomAdds = room._legendRoomAdds or {}
  if room._legendRoomAdds[q.id] then return true, "already" end
  room._legendRoomAdds[q.id] = true
  for _, l in ipairs({ "doors", "npcs", "obstacles", "triggers", "props" }) do
    for _, e in ipairs(type(ad[l]) == "table" and ad[l] or {}) do
      room[l] = room[l] or {}
      if not find(room[l], e.id) then
        local x = copy(e)
        if l == "triggers" then x.y = x.y or 0; x.h = x.h or 4000 end
        room[l][#room[l] + 1] = x
      end
    end
  end
  for _, en in ipairs(type(ad.entries) == "table" and ad.entries or {}) do
    room.entries = room.entries or {}
    room._entryKeys = room._entryKeys or {}
    local ix = room._entryKeys[en.key]
    if not ix then ix = #room.entries + 1; room.entries[ix] = copy(en.at); room._entryKeys[en.key] = ix end
    local bd = en.backDoor
    local far = bd and c.rooms[bd.room]
    local _, d2 = find(far and far.doors, bd and bd.door)
    if d2 and d2.to then d2.to.entry = ix end
  end
  return true
end

-- the content pass (LegendRoad.apply calls it first)
function M.apply(c)
  M.stats.applied, M.stats.locks, M.stats.roadMarks, M.stats.adds = 0, 0, 0, 0
  M.stats.why = {}
  local list = M.collect(c)
  M.keys = {}
  M._applied = c
  for _, K in ipairs(list) do
    M.keys[K.item] = K
    local q = c.quests[K.lq]
    if type(q.roadMark) == "table" and not q.roadMark._legendKey then
      q.roadMark._legendKey = true
      q.roadMark.open = M.both(q.roadMark.open, K)
      M.stats.roadMarks = M.stats.roadMarks + 1
    end
    for _, lk in ipairs(K.locks or {}) do
      local ok, why = M.lock(c, K, lk)
      if ok then M.stats.locks = M.stats.locks + 1 else M.stats.why[#M.stats.why + 1] = K.lq .. ": " .. tostring(why) end
    end
    M.stats.applied = M.stats.applied + 1
  end
  local ids = {}
  for id, q in pairs(c and c.quests or {}) do if type(q.roadAdds) == "table" then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local ok, why = M.roadAdd(c, c.quests[id])
    if ok then M.stats.adds = M.stats.adds + 1 else M.stats.why[#M.stats.why + 1] = id .. ": " .. tostring(why) end
  end
  local rids = {} -- legends13: roomAdds (lists)
  for id, q in pairs(c and c.quests or {}) do if type(q.roomAdds) == "table" then rids[#rids + 1] = id end end
  table.sort(rids)
  for _, id in ipairs(rids) do
    for _, ad in ipairs(c.quests[id].roomAdds) do
      local ok, why = M.roomAdd(c, c.quests[id], ad)
      if ok then M.stats.adds = M.stats.adds + 1 else M.stats.why[#M.stats.why + 1] = id .. ": " .. tostring(why) end
    end
  end
  pcall(function() require("src.colosseum.plus.legends.LegendGems").apply(c) end) -- cphome1: JIRACHI / CELEBI's gem seals, DR. ISCA's gem + homecoming lines (legends/LegendGems)
  return M.stats
end

-- ---- the key ITEM rows (plus/items/PlusItems) ---------------------------------------------------------------------
function M.installItems(PI)
  if type(PI) ~= "table" or type(PI.ROWS) ~= "table" then return false end
  local n = 0
  for key, K in pairs(M.keys) do
    if type(K.row) == "number" and PI.ROWS[K.row] == nil then
      local r = { key = key, id = K.row, legendKey = K.lq }
      PI.ROWS[K.row] = r
      PI.BY_KEY[key] = r
      n = n + 1
    end
  end
  if not PI._legendKeys then
    PI._legendKeys = true
    local oHas = PI.has
    PI.has = function(store, key, ...)
      local K = M.keys[key]
      if K then return M.owned(store, K) end
      return oHas(store, key, ...)
    end
  end
  M.stats.installed = M.stats.installed + n
  return true
end

-- a save already through a gate keeps access: the key flag set once, the key quest marked done
function M.migrate(store)
  local n = 0
  for _, K in pairs(M.keys) do
    if M.needsMigration(store, K) then
      store:setFlag(M.flagOf(K), true)
      pcall(store.setFlag, store, K.quest .. ".migrated", true)
      local okQ, st = pcall(store.quest, store, K.quest)
      if okQ and st ~= "done" then pcall(store.setQuest, store, K.quest, "done") end
      store.dirty = true
      n = n + 1
    end
  end
  M.stats.migrated = M.stats.migrated + n
  return n
end

-- legends12: the MARKET CARD (SQ38's reward, flag sq38.key) is honoured in THE UNDER's marts - 10% off (the disc's
-- money marts there; rooms M4_*); coupon marts and every other town are unchanged. One wrap of FieldShop:price
-- (FieldShop:buy charges self:price, so the shown price and the charge agree).
M.DISCOUNT = { flag = "sq38.key", prefix = "M4", rate = 0.9 }
function M.discounted(price, roomName, owned)
  if not owned or type(price) ~= "number" or price <= 0 then return price end
  if type(roomName) ~= "string" or roomName:sub(1, #M.DISCOUNT.prefix) ~= M.DISCOUNT.prefix then return price end
  return math.max(1, math.floor(price * M.DISCOUNT.rate + 0.5))
end
function M.installDiscount()
  local ok, S = pcall(require, "src.colosseum.field.FieldShop")
  if not ok or type(S) ~= "table" or S._l12card then return end
  S._l12card = true
  local oPrice = S.price
  function S:price(id)
    local p = oPrice(self, id)
    local C = package.loaded["src.colosseum.front.Coupon9"]
    if C and C.isCoupon and C.isCoupon(self) then return p end
    local st = M._store
    local okF, owned = pcall(function() return st and st:flag(M.DISCOUNT.flag) end)
    local rec = self.f and self.f.rec
    return M.discounted(p, rec and (rec.name or rec.archive), okF and owned)
  end
end

-- LegendField.tick: rows installed once per content, migration once per store
function M.tick(session)
  if not session then return end
  M.installDiscount()
  local c = session.watcher and session.watcher.content
  if c and M._content ~= c then
    if M._applied ~= c then pcall(M.apply, c) end
    local okP, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
    if okP then M.installItems(PI) end
    M._content = c
  end
  local store = session.store
  if store and M._store ~= store then
    M._store = store
    pcall(M.migrate, store)
  end
end

return M
