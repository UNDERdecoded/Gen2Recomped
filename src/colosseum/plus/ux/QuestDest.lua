-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-QUESTFLOW-1 (-- cpqflow1): WHERE THE TRACKED QUEST GOES NEXT (user 2026-12-27, verbatim: "If tracking a
-- quest show it on the travel map highlighted in the area your supposed to go").
--
-- current(c, store, qid): the quest's next step - the first unticked step (its `flag` clear; the hand-in last), or for a quest
--   not started yet its giver's place - and its DESTINATION: step.where, else step.dest, else the quest's own `where`. A
--   quest in NOPLACE (or a step with dest = false) has no fixed place: it carries a HINT instead (the line here, else the
--   step's text) and the map shows the hint, no marker.
-- areaOf(c, room): where a room sits on the world map -
--   { kind = "disc", room } a disc room (the map's place of its area: "M1_houseA_1F" -> Phenac's marker),
--   { kind = "town", id, near } a + town with a map marker (town/TownMap),
--   { kind = "road", id, a, b } a + road (its two end places; the step's z along it picks the spot between their markers),
--   found through the door graph for every other + room (dungeons, interiors: the nearest disc room / + town / road out
--   through doors, overlays' doors into + rooms and the quests' roadMark doors). A + room's `base` is only its geometry
--   host (202 rooms build on Phenac's house), so it is never used for the map (the old PlusMap rule put them all in Phenac).
-- PlusMap draws the highlight (ring + glow in the quest's MAIN / SIDE colour, the callout, the road lit) on the world map
-- screen - the FLY / FAST TRAVEL map and the P*DA's map alike.

local M = {}
M.MAX_HOPS = 8

-- quests whose steps have no fixed place (the hint shown instead of a marker)
M.NOPLACE = {
  home1 = "Wherever a purified legendary of yours was first held - its old home.",
  home2 = "Follow the riddle the legendary told you: it names its old home.",
  dnraid = "Raids hit a different town shop each time - the shop's people say where.",
  p1 = "Team Snagem's hideout - the prologue (no map yet).", sq01 = "Team Snagem's hideout - the prologue (no map yet).",
  sq02 = "Team Snagem's hideout - the prologue (no map yet).",
}

-- the map spot of a current() result: its room's area; a room only reached by a scripted ride / warp (the moon, the time
-- grove, the league's halls...) falls back to the quest's own `where`, then to the nearest earlier step's room that has one
function M.spot(c, cur)
  if not (cur and cur.where) then return nil end
  local a = M.areaOf(c, cur.where.room)
  if a then return a, cur.where end
  local q = cur.q
  if type(q.where) == "table" and q.where.room then a = M.areaOf(c, q.where.room); if a then return a, q.where end end
  local steps = type(q.steps) == "table" and q.steps or {}
  for i = (cur.index or #steps) - 1, 1, -1 do
    local w = steps[i] and steps[i].where
    if type(w) == "table" and w.room then a = M.areaOf(c, w.room); if a then return a, w end end
  end
  return nil
end

local function stepDone(store, qid, s) return s.flag and store:flag(qid .. "." .. s.flag) or false end

-- the next step of quest qid: { q, step, index, where, hint, text } (nil: unknown / done quest)
function M.current(c, store, qid)
  local q = qid and c.quests and c.quests[qid]
  if not q then return nil end
  local st = store:quest(qid)
  if st == "done" then return nil end
  local steps = type(q.steps) == "table" and q.steps or {}
  local step, index
  if st ~= nil then
    for i, s in ipairs(steps) do
      if not stepDone(store, qid, s) then step, index = s, i; break end
    end
  end
  local out = { q = q, qid = qid, step = step, index = index }
  if st == nil then
    out.where = (type(q.where) == "table" and q.where.room) and q.where or ((steps[1] and type(steps[1].where) == "table") and steps[1].where) or nil
  elseif step then
    if step.dest == false then out.where = nil
    elseif type(step.where) == "table" and step.where.room then out.where = step.where
    elseif type(step.dest) == "table" and step.dest.room then out.where = step.dest
    elseif not M.NOPLACE[qid] and type(q.where) == "table" and q.where.room then out.where = q.where end
  else
    out.where = (type(q.where) == "table" and q.where.room) and q.where or nil
  end
  if not out.where then out.hint = M.NOPLACE[qid] or true end
  return out
end

-- the door graph (undirected, per content table)
local graphs = setmetatable({}, { __mode = "k" })
local function graphOf(c)
  local gph = graphs[c]
  if gph then return gph end
  gph = {}
  local function link(a, b)
    if type(a) ~= "string" or type(b) ~= "string" or a == b then return end
    gph[a] = gph[a] or {}; gph[b] = gph[b] or {}
    gph[a][b] = true; gph[b][a] = true
  end
  for id, r in pairs(c.rooms or {}) do
    for _, d in ipairs(r.doors or {}) do link(id, d.to and d.to.room) end
  end
  for room, o in pairs(c.overlays or {}) do
    for _, d in ipairs(o.doors or {}) do link(room, d.to and d.to.room) end
  end
  for _, q in pairs(c.quests or {}) do
    local rm = q.roadMark
    if type(rm) == "table" then
      for _, m in ipairs(rm[1] and rm or { rm }) do
        if type(m) == "table" and m.newDoor and m.newDoor.to then link(m.room, m.newDoor.to.room) end
      end
    end
  end
  graphs[c] = gph
  return gph
end
M.graphOf = graphOf

-- + rooms reached only by a scripted ride / time slip / train (no door chain to the map): where their way in starts
M.ANCHOR = {
  { "plus:e10_", "M3_out" }, { "plus:e11_", "M3_out" }, { "plus:lq15_", "M3_out" }, -- the Relic Depths' TIME GROVE under Agate
  { "plus:lq04_", "plus:cinderstep" },                                                -- the shaft under CINDERSTEP's volcano
  { "plus:i7_", "plus:road_r4" },                                                     -- the freight platform off R4
  { "plus:three_crowns", "plus:ice_road" },                                           -- cpplaces1: THE THREE CROWNS (the AERIE II's drop skiff; the ship moors off the ice road)
}

local function classify(c, room)
  if type(room) ~= "string" then return nil end
  for _, an in ipairs(M.ANCHOR) do if room:sub(1, #an[1]) == an[1] and room ~= an[2] then room = an[2]; break end end
  if room:sub(1, 5) ~= "plus:" then return { kind = "disc", room = room } end
  local r = c.rooms and c.rooms[room]
  if not r then return nil end
  if type(r.townMap) == "table" then return { kind = "town", id = room, near = r.townMap.near } end
  local seg = type(r.segment) == "table" and r.segment or nil
  if r.road and seg and seg.a and seg.b then
    local len = 0
    for _, p in ipairs(seg.curve or {}) do if type(p) == "table" and tonumber(p[1]) and p[1] > len then len = p[1] end end
    return { kind = "road", id = room, a = seg.a.place, b = seg.b.place, len = len > 0 and len or nil }
  end
  if r.road and type(r.base) == "string" then return { kind = "road", id = room, a = r.base, b = r.base } end
  return false -- a + room off the map: look through its doors
end

-- where room sits on the world map (nil = no way found)
function M.areaOf(c, room)
  local first = classify(c, room)
  if first then return first end
  if first == nil then return nil end
  local gph = graphOf(c)
  local seen, frontier = { [room] = true }, { room }
  for _ = 1, M.MAX_HOPS do
    local nextF, best = {}, nil
    for _, r in ipairs(frontier) do
      local nb = {}
      for n in pairs(gph[r] or {}) do nb[#nb + 1] = n end
      table.sort(nb)
      for _, n in ipairs(nb) do
        if not seen[n] then
          seen[n] = true
          local k = classify(c, n)
          if k then
            local rank = (k.kind == "disc" and 1) or (k.kind == "town" and 2) or 3
            if not best or rank < best.rank then best = { rank = rank, k = k } end
          elseif k == false then nextF[#nextF + 1] = n end
        end
      end
    end
    if best then best.k.via = room; return best.k end
    if #nextF == 0 then break end
    frontier = nextF
  end
  return nil
end

-- does every step of quest qid resolve (a map area, or an explicit no-place hint)? -> ok, list of bad step ids (tests)
function M.audit(c, qid)
  local q = c.quests[qid]
  local bad = {}
  for i, s in ipairs(q.steps or {}) do
    local w = (type(s.where) == "table" and s.where) or (type(s.dest) == "table" and s.dest) or (type(q.where) == "table" and q.where.room and q.where) or nil
    local ok
    if s.dest == false or M.NOPLACE[qid] then ok = true
    elseif w then ok = M.spot(c, { q = q, qid = qid, step = s, index = i, where = w }) ~= nil end
    if not ok then bad[#bad + 1] = s.id or tostring(i) end
  end
  return #bad == 0, bad
end

return M
