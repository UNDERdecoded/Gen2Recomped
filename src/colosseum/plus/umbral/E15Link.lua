-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 5: chapter E15 "Foreshadow" joined to the SALTWIND ISLES lighthouse (COLOSSEUM_PLUS.md 3.5
-- E15). The lighthouse room `plus:saltwind_light` is KYOGRE's (its file is not edited): at content load (from
-- postgame/CellKit.apply's "-- postgame3" line) this adds, by id and only once,
--   * NESSA (Gateon Port's radio keeper, KEEPER BRAM's guest) by the keeper's room's east wall with her RADIO SET, from
--     the moment E15 is offered (E13 done) - she stays after it;
--   * the LAMP ROOM's TELESCOPE on its pier by the seaward window (the scene's subject) and its trigger (uxHint "clue");
--   * the STORM's flicker: lightning glows in the seaward window (the room's own glow list, ocean.glows) while the
--     quest runs.
-- Nothing of the disc is read or written here; nothing of KYOGRE's (mirrors, BRAM, the stair) moves.

local M = {}
M.ROOM = "plus:saltwind_light"
M.stats = { applied = 0, added = 0 }

local GATE = { all = { { credits = true }, { flag = "e13.done" } } }
local RUNS = { all = { { flag = "e15.asked" }, { flag = "e15.done", is = false } } }
M.GATE, M.RUNS = GATE, RUNS

local function find(list, id) for i, e in ipairs(list or {}) do if e.id == id then return i, e end end return nil end
local function add(t, list, e)
  t[list] = t[list] or {}
  if not find(t[list], e.id) then t[list][#t[list] + 1] = e; M.stats.added = M.stats.added + 1 end
end

-- the entities (pure data; the tests read them)
M.NPCS = {
  { id = "e15_nessa", char = 25, x = 34, y = 0, z = -4, f = 270, talk = "e15.talk_nessa", name = "e15.nessa_name", when = GATE },
}
M.PROPS = {
  { id = "e15_radio", piece = "signage.wall_terminal", x = 52, y = 0, z = -2, f = 270, scale = 0.55, when = GATE },
  { id = "e15_scope", piece = "legends.scope_small", x = 36, y = 40, z = -146, f = 300 },
}
M.TRIGGERS = {
  { id = "e15_scope_at", x = 36, y = 40, z = -138, w = 16, d = 12, h = 30, script = "e15.scope", uxHint = "clue" },
  { id = "e15_radio_at", x = 50, y = 0, z = -2, w = 8, d = 10, h = 30, script = "e15.radio", when = GATE, uxHint = "clue" },
}
-- the storm's lightning in the seaward window (x 56; the room is closed, so the flashes sit just inside the glass): cold
-- white flashes, out of step
M.GLOWS = {
  { 50, 64, -116, 18, c = { 0.75, 0.82, 1.0 }, a = 0.4, pulse = 0.35, when = RUNS },
  { 46, 54, -108, 12, c = { 0.6, 0.7, 1.0 }, a = 0.3, pulse = 0.21, when = RUNS },
}

function M.apply(c)
  local rooms = c and c.rooms
  local room = type(rooms) == "table" and rooms[M.ROOM]
  if type(room) ~= "table" then return false end
  if room._e15 then return true end
  room._e15 = true
  for _, e in ipairs(M.NPCS) do add(room, "npcs", e) end
  for _, e in ipairs(M.PROPS) do add(room, "props", e) end
  for _, e in ipairs(M.TRIGGERS) do add(room, "triggers", e) end
  room.ocean = room.ocean or {}
  room.ocean.glows = room.ocean.glows or {}
  for k, g in ipairs(M.GLOWS) do
    local dup = false
    for _, h in ipairs(room.ocean.glows) do if h._e15 == k then dup = true end end
    if not dup then local cp = {}; for kk, v in pairs(g) do cp[kk] = v end; cp._e15 = k; room.ocean.glows[#room.ocean.glows + 1] = cp end
  end
  M.stats.applied = M.stats.applied + 1
  return true
end

return M
