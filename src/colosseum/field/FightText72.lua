-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FIELD TEXT FROM FIGHT_COMMON'S TABLES (story round 72).
--
-- User-visible bug (round 72 sweep, r72e): talking to the POKeMON on Mt. Battle's rest-stop counter (D2_rest_2 row 2,
-- fn 11: native 54 with message 23633) showed the port's note "Message 23633 is not in this room's text.". The id is
-- in fight_common's "tool_fight" table (BattleImport writes it as colosseum_text/tool_fight.lua), as are the rest
-- stops' AREA lines 23634-23647 the rest rooms' fn 8 uses. In the game fight_common's message tables are resident
-- with the field's (the battle lines need them in any room), so a field message id resolves there too.
-- Also (same scan, scratch r72 lua72/msgscan72.lua: every room-script message push against the cached tables): 85
-- pushes resolve only in tool_fight (every Mt. Battle rest stop, the valley / magma / cloud areas' fns 43 / 44,
-- the crater's fns 5 / 14), and M2_enter_1F_2 (no text of its own in the index) uses two lines of M2_enter_1F's.
-- RECONSTRUCTED: the search order (room, common, tool_fight, fight, then a "<room>_N" variant's base room); the
-- game's own table list for a message id was not read. No game data here.

local M = {}
M.ON = true
M.TABLES = { "tool_fight", "fight" }
M.stats = { hits = 0, misses = 0 }

function M.lookup(ev, id)
  if not M.ON or not id or not (ev and ev.f and ev.f.cache) then return nil end
  ev._ft72 = ev._ft72 or {}
  for _, name in ipairs(M.TABLES) do
    local t = ev._ft72[name]
    if t == nil then
      local ok, v = pcall(ev.f.cache.loadLua, ev.f.cache, "data/generated/colosseum_text/" .. name .. ".lua")
      t = ok and type(v) == "table" and v or false
      ev._ft72[name] = t
    end
    if t and t[id] then M.stats.hits = M.stats.hits + 1; return t[id] end
  end
  -- a second version of a room ("M2_enter_1F_2") without text of its own: the base room's
  local rec = ev.f.rec
  local name = rec and (rec.archive or rec.name)
  local base = name and name:match("^(.-)_%d+$")
  if base and not (rec.field and rec.field.text) then
    local key = "room:" .. base
    local t = ev._ft72[key]
    if t == nil then
      local ok, v = pcall(ev.f.cache.loadLua, ev.f.cache, "data/generated/colosseum_text/" .. base .. ".lua")
      t = ok and type(v) == "table" and v or false
      ev._ft72[key] = t
    end
    if t and t[id] then M.stats.hits = M.stats.hits + 1; return t[id] end
  end
  M.stats.misses = M.stats.misses + 1
  return nil
end

return M
