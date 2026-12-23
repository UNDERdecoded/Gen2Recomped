-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 20: E16 ORRE SURVEY's four WILD regions get their survey sites (COLOSSEUM_PLUS.md 3.5 E16,
-- 19.49 "not done": the wilds had sightings / catches / rare / Shadow tasks only). Joined at content load from
-- umbral/E16Link.apply (one "-- legends20" line), after the book is loaded:
--   * the BOOK (quests/e16 `survey`): a BENCHMARK and a PANORAMA task per wild region (kind "site", 2 points each, the
--     same flags as the towns' - e16.site_<id>), so the REPORT, the board's TASKS (THE WILDS) and the DAILY picks count them;
--   * E16's scripts: bench_<region> / photo_<region>, the towns' site rule (a look line before the survey, the first
--     visit records it, a DAILY site pays once a day from RANK 1);
--   * the rooms: a walk-up trigger (uxHint clue) and its library pieces - a benchmark signpost + stone, the survey
--     camera's tripod - in a fitting + room of each region (no room file is edited; open after the credits).
-- The lines are text/en/e16w.lua (ns e16). Original code, no disc data.
local M = {}
M.stats = { applied = 0, sites = 0, rooms = 0 }
local OPEN = { credits = true }

-- region -> its room, the benchmark (signpost spot) and the tripod; the trigger stands 12 u in front (camera side, +z)
-- and the panorama's second shot looks at `view` (an id of the room)
M.SITES = {
  { region = "saltwind", room = "plus:saltwind_cove", bench = { 110, 0, 150, 0 }, photo = { -172, 0, -96, 180 }, view = "moored_boat" },
  { region = "caldera", room = "plus:es_steppe", bench = { 184, 12, -176, 0 }, photo = { 90, 0, 40, 180 }, view = "es_stone" },
  { region = "highmesa", room = "plus:lq09_mesa", bench = { -30, 0, 150, 0 }, photo = { 20, 0, 30, 180 }, view = "arch" },
  { region = "frontier", room = "plus:bv_basin", bench = { 40, 40, 236, 0 }, photo = { -36, 40, 196, 180 }, view = "bv_bloom" },
}
local DAILY_ITEMS = { 108, 106, 108, 110 } -- STARDUST, PEARL, STARDUST, NUGGET (the disc's rows; as quests/e16)

local function has(list, v) for _, x in ipairs(list or {}) do if x == v then return true end end return false end

-- the towns' site rule (quests/e16.lua site()), for a wild region
function M.siteScript(kind, region, book, view)
  local id = kind .. "_" .. region
  return function(p)
    p.speaker(nil)
    if not p.flag("asked") then p.say(kind .. "_idle"); return end
    local fresh = not p.flag("site_" .. id)
    if fresh then
      if kind == "photo" then
        local shot = p.scenePlay and pcall(p.scenePlay, nil, {
          { on = "e16_tripod_" .. region, frame = "medium", from = 200, secs = 0.1, hold = 0.4, say = "photo_frame" },
          { on = { "e16_tripod_" .. region, view }, frame = "wide", from = 160, secs = 1.6, hold = 0.3, shake = 0.2, say = "photo_" .. region },
        }, {})
        if not shot then p.say("photo_frame"); p.say("photo_" .. region) end
        p.say("photo_taken")
      else
        p.say("bench_" .. region); p.say("bench_set")
      end
      p.setFlag("site_" .. id)
    end
    if p.flag("rank1") then
      local today = p.today and p.today() or ""
      local daily = p.surveyDaily and p.surveyDaily(book) or {}
      if has(daily, id) and p.var("daily_" .. id) ~= today then
        p.setVar("daily_" .. id, today)
        local pts = (tonumber(p.var("daily_points")) or 0) + 2
        p.setVar("daily_points", pts)
        p.say("daily_done", { n = pts })
        local k = (tonumber(p.var("daily_count")) or 0) + 1
        p.setVar("daily_count", k)
        p.giveItem(DAILY_ITEMS[(k - 1) % #DAILY_ITEMS + 1], 1)
        return
      end
    end
    if not fresh then p.say(kind .. "_again") end
  end
end

-- the pieces and the walk-up triggers of one site record (pure: tests)
function M.roomParts(s)
  local b, ph, r = s.bench, s.photo, s.region
  local props = {
    { id = "e16_benchmark_" .. r, piece = "original3.signpost_old", x = b[1], y = b[2], z = b[3], f = b[4] or 0, when = OPEN },
    { id = "e16_benchstone_" .. r, piece = "desert.stone_a", x = b[1] + 9, y = b[2], z = b[3] + 3, f = 30, scale = 0.35, solid = false, when = OPEN },
    { id = "e16_tripod_" .. r, piece = "legends.scope_small", x = ph[1], y = ph[2], z = ph[3], f = ph[4] or 0, when = OPEN },
  }
  local triggers = {
    { id = "e16_bench_at_" .. r, x = b[1], y = b[2], z = b[3] + 12, w = 16, d = 12, h = 30, script = "e16.bench_" .. r, when = OPEN, uxHint = "clue" },
    { id = "e16_photo_at_" .. r, x = ph[1], y = ph[2], z = ph[3] + 12, w = 16, d = 12, h = 30, script = "e16.photo_" .. r, when = OPEN, uxHint = "clue" },
  }
  return props, triggers
end

function M.apply(c)
  local q = c and c.quests and c.quests.e16
  local book = q and q.survey
  if not (book and q.scripts) then return false end
  M.stats.applied = M.stats.applied + 1
  local known = {}
  for _, t in ipairs(book.tasks or {}) do known[t.id] = true end
  for _, s in ipairs(M.SITES) do
    local room = c.rooms and c.rooms[s.room]
    if room then
      for _, kind in ipairs({ "bench", "photo" }) do
        local id = kind .. "_" .. s.region
        if not known[id] then
          book.tasks[#book.tasks + 1] = { id = id, kind = "site", region = s.region, site = kind, room = s.room, points = 2, wild = true }
          known[id] = true
          M.stats.sites = M.stats.sites + 1
        end
        q.scripts[id] = q.scripts[id] or M.siteScript(kind, s.region, book, s.view)
      end
      if not room._e16wilds then
        room._e16wilds = true
        local props, trigs = M.roomParts(s)
        room.props = room.props or {}; room.triggers = room.triggers or {}
        for _, pr in ipairs(props) do room.props[#room.props + 1] = pr end
        for _, t in ipairs(trigs) do room.triggers[#room.triggers + 1] = t end
        M.stats.rooms = M.stats.rooms + 1
      end
    end
  end
  return true
end

return M
