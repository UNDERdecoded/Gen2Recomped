-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: the GameCube host (src/colosseum/ColosseumRuntime.lua) as a
-- source: Pokemon Colosseum, Heart of Orre and Pokemon XD (ach3).
--
--   install(host)   one line at the end of the runtime's boot
--   optionRows(S)   the two rows of OPTIONS (ColoOptionsSettings.SCHEMA)
--
-- Nothing is hooked into a story script or a battle: every condition is read
-- from the running game's own state, so an old save earns what it already
-- did. host.update looks for a new field every POLL frames, which costs one
-- count and one comparison on the others.
--
-- WHICH GAME: XD boots with its own version, Heart of Orre is a Colosseum boot
-- with host.plus. The choice is made once per boot, so a Colosseum save can
-- only ever feed Colosseum's list and a Heart of Orre slot only its own.
--
-- What a list can read (save = the view below):
--   flag 1033            a story flag of the disc's game
--   flag "ns.name"       a Heart of Orre flag;  "q:id" = that quest is done
--   value "name"         M.VALUES

local A = require("src.achievements.Achievements")
local Lists = require("src.achievements.Lists")

local M = { POLL = 15 }

local function count(t)
  local n = 0
  if type(t) == "table" then for _, v in pairs(t) do if v then n = n + 1 end end end
  return n
end

-- one table, refilled only when the field changes
local view = { flags = {}, st = {}, doc = false, xd = false, shadows = false, game = "colosseum" }
M.view = view

local function set(v, id)
  if v.xd then local x = v.xd; return (x.flags[id] or (x.vals[id] or 0) ~= 0) and true or false end
  return (v.flags[id] or 0) ~= 0
end

local function shadowCount(v, field)
  local n = 0
  if v.shadows then
    for _, r in pairs(v.shadows) do
      if type(r) == "table" and r.snag and r[field] and set(v, r[field]) then n = n + 1 end
    end
  end
  return n
end

local function prefixed(doc, prefix)
  local n = 0
  if doc then for k, on in pairs(doc.flags) do if on and k:find(prefix, 1, true) == 1 then n = n + 1 end end end
  return n
end

-- "q:id" -> "id" and the badge flags, built once: a check makes no new strings
local QUEST = setmetatable({}, { __index = function(t, id)
  local q = id:sub(1, 2) == "q:" and id:sub(3) or false
  t[id] = q
  return q
end })
local BADGE = {}
for i = 1, 8 do BADGE[i] = "hm.badge_" .. i end

local function any(v, fn)
  for _, m in ipairs(v.st.party or {}) do if fn(m) then return 1 end end
  return 0
end

local function lightTier(v)
  local top = 0
  for _, m in ipairs(v.st.party or {}) do
    local t = type(m.light) == "table" and tonumber(m.light.tier) or 0
    if t > top then top = t end
  end
  return top
end

M.VALUES = {
  snagged = function(v) return shadowCount(v, "snag") end,
  purified = function(v) return shadowCount(v, "pur") end,
  -- Heart of Orre: the disc's Shadow Pokemon and the new ones
  snaggedAll = function(v) return shadowCount(v, "snag") + prefixed(v.doc, "shadow.snag_") end,
  coupons = function(v) return tonumber(v.st.coupons) or 0 end,
  -- Heart of Orre
  sideQuests = function(v)
    local n = 0
    for id, s in pairs(v.doc and v.doc.quests or {}) do if s == "done" and id:find("^sq%d+$") then n = n + 1 end end
    return n
  end,
  gems = function(v) return prefixed(v.doc, "lgem.lq") end,
  homecomings = function(v) return prefixed(v.doc, "home1.lq") end,
  raidPrizes = function(v) return prefixed(v.doc, "raid.pure_") end,
  longResearch = function(v) return prefixed(v.doc, "research.done_l_") end,
  dailyResearch = function(v) return v.doc and tonumber(v.doc.vars["research.dailyDone"]) or 0 end,
  wildCaught = function(v) return v.doc and tonumber(v.doc.vars["plus.caughtCount"]) or 0 end,
  fame = function(v) return v.doc and tonumber(v.doc.vars["league.fame_count"]) or 0 end,
  light = lightTier,
  hatched = function(v) return any(v, function(m) return m.hatched == true end) end,
  places = function(v) return v.doc and type(v.doc.road) == "table" and count(v.doc.road.visited) or 0 end,
  summonWins = function(v)
    local s = v.doc and type(v.doc.summon) == "table" and v.doc.summon.stats
    return s and tonumber(s.wins) or 0
  end,
  outpostLevel = function(v) return v.doc and type(v.doc.outpost) == "table" and tonumber(v.doc.outpost.level) or 0 end,
  outpostPlaced = function(v)
    local s = v.doc and type(v.doc.outpost) == "table" and v.doc.outpost.stats
    return s and tonumber(s.placed) or 0
  end,
  outposts = function(v) return v.doc and type(v.doc.outpost) == "table" and count(v.doc.outpost.bases) or 0 end,
  statues = function(v)
    local n = 0
    for _, b in pairs(v.doc and type(v.doc.outpost) == "table" and v.doc.outpost.bases or {}) do
      for _, p in pairs(type(b) == "table" and b.pieces or {}) do
        if type(p) == "table" and type(p.b) == "string" and p.b:find("st_", 1, true) == 1 then n = n + 1 end
      end
    end
    return n
  end,
}

-- ach4: POKEMON XD. st = XdState.current: vals[964] = the story value, snags = the Shadow records, chamber20 = the
-- PURIFY CHAMBER, party / boxes = the POKeMON. OWN is filled one box (or set) per look, all of it when a save opens.
local OWN = { kinds = {}, n = 0, at = 0 }
local PLACES = 10 -- the party + the chamber, then eight boxes
local function ownOne(m)
  local s = type(m) == "table" and not m.egg and (tonumber(m.origSpecies) or tonumber(m.species))
  if s and s > 0 and not OWN.kinds[s] then OWN.kinds[s] = true; OWN.n = OWN.n + 1 end
end
function M.ownScan(st, at)
  if at > 0 then
    local bx = type(st.boxes) == "table" and st.boxes[at]
    if bx and type(bx.mons) == "table" then for _, m in pairs(bx.mons) do ownOne(m) end end
    return
  end
  for _, m in ipairs(st.party or {}) do ownOne(m) end
  for _, set in ipairs(st.chamber20 and st.chamber20.sets or {}) do
    ownOne(set.shadow)
    for _, m in ipairs(set.normals or {}) do ownOne(m) end
  end
end
local function ownAll(st)
  OWN.kinds, OWN.n, OWN.at = {}, 0, 0
  for i = 0, PLACES - 2 do M.ownScan(st, i) end
end

local NONE = {}
local function records(v, field, with)
  local n = 0
  for _, r in pairs(v.xd and v.xd.snags or NONE) do
    if type(r) == "table" and r[field] and (not with or r[with]) then n = n + 1 end
  end
  return n
end
local function xdVal(v, id)
  local x = v.xd
  if not x then return 0 end
  return tonumber(x.vals[id]) or (x.flags[id] and 1) or 0
end
local function sets(v, ring)
  local n = 0
  for _, s in ipairs(v.xd and v.xd.chamber20 and v.xd.chamber20.sets or NONE) do
    if s.shadow and s.shadow.shadow and not s.shadow.purified and #(s.normals or NONE) >= ring then n = n + 1 end
  end
  return n
end
-- the lines that live at each POKe SPOT (the game's species numbers): a kind, then what it becomes
local SPOTS = { rock = { { 27, 28 }, { 207 }, { 332, 333, 334 } }, oasis = { { 187, 188, 189 }, { 231, 232 }, { 311, 312 } },
  cave = { { 41, 42, 169 }, { 382, 383, 384 }, { 194, 195 } } }
local function spot(name)
  local n = 0
  for _, line in ipairs(SPOTS[name]) do
    for _, s in ipairs(line) do if OWN.kinds[s] then n = n + 1 break end end
  end
  return n
end
do
  local V = M.VALUES
  local snagged, purified = V.snagged, V.purified
  V.snagged = function(v) if v.xd then return records(v, "snagged") end return snagged(v) end
  V.purified = function(v) if v.xd then return records(v, "purified") end return purified(v) end
  V.regained = function(v) return records(v, "missed", "snagged") end
  V.fullSets = function(v) return sets(v, 4) end
  V.busySets = function(v) return sets(v, 0) end
  V.kinds = function() return OWN.n end
  V.spotRock = function() return spot("rock") end
  V.spotOasis = function() return spot("oasis") end
  V.spotCave = function() return spot("cave") end
  V.spotKinds = function() return spot("rock") + spot("oasis") + spot("cave") end
  V.eevee = function()
    local k = OWN.kinds
    return (k[134] or k[135] or k[136] or k[196] or k[197]) and 1 or 0
  end
  V.hordel = function(v) return xdVal(v, 1482) end
  -- 1433 = the best run so far, 1478 = the run going on
  V.mtBattle = function(v) return math.max(xdVal(v, 1433), xdVal(v, 1478)) end
  V.cds = function(v)
    local n = 0
    if v.xd then for id = 1789, 1838 do if set(v, id) then n = n + 1 end end end
    return n
  end
  V.pyriteColo = function(v) return xdVal(v, 1754) end
  V.realgamColo = function(v) return xdVal(v, 1755) end
  -- the ones EAGUN has rewarded + the one just won
  V.orreColo = function(v) return xdVal(v, 1730) + (v.xd and set(v, 1855) and 1 or 0) end
end
-- "s:270" the story value, "s:end" home after the credits, "sn:73" / "pu:73" a Shadow record; split once
local XDFLAG = setmetatable({}, { __index = function(t, id)
  local k, n = id:match("^(%a+):(%w+)$")
  local r = { kind = k, n = tonumber(n) or n }
  t[id] = r
  return r
end })
local function xdFlag(v, id)
  local c, x = XDFLAG[id], v.xd
  if c.kind == "s" then
    local at = xdVal(v, 964)
    if c.n ~= "end" then return at >= c.n end
    -- 970 is set as GREEVIL falls, still in his dome; the credits end in Michael's home
    return at >= 980 or (at >= 970 and x.at ~= nil and x.at.room ~= nil and x.at.room ~= "D6_dome_2F")
  end
  local r = x.snags and x.snags[c.n]
  return r ~= nil and (c.kind == "sn" and r.snagged or c.kind == "pu" and r.purified) == true
end

local function badges(v)
  local n = 0
  if v.doc then for i = 1, 8 do if v.doc.flags[BADGE[i]] then n = n + 1 end end end
  return n
end

-- the same text for the live game and for a save document (imports)
function M.saveId(game, tid) return tid and (game .. "|" .. tostring(tid)) or nil end

M.adapter = {
  saveKey = function(v) return M.saveId(v.game, v.tid) end,
  saveName = function(v) -- achsave1
    return v.game == "cplus" and v.slot and ("Slot " .. tostring(v.slot)) or nil
  end,
  flag = function(v, id)
    if type(id) == "number" then return set(v, id) end
    if v.xd then return xdFlag(v, id) end -- ach4
    if not v.doc then return false end
    if QUEST[id] then return v.doc.quests[QUEST[id]] == "done" end
    return v.doc.flags[id] == true
  end,
  badges = badges,
  level = function(v)
    local top = 0
    for _, m in ipairs(v.st.party or {}) do if not m.egg then top = math.max(top, tonumber(m.level) or 0) end end
    return top
  end,
  party = function(v)
    local n = 0
    for _, m in ipairs(v.st.party or {}) do if m.species then n = n + 1 end end
    return n
  end,
  money = function(v) return tonumber(v.st.money) or 0 end,
  value = function(v, name)
    local fn = M.VALUES[name]
    return fn and fn(v) or 0
  end,
  volume = function()
    local S = require("src.colosseum.ColoOptionsSettings")
    return tonumber(S.get(S.doc(), "sfxVol"))
  end,
}

------------------------------------------------------------------ the running game

local host, field, wait = nil, nil, 0

function M.gameOf(h)
  if h.version == "xd" then return "xd" end
  return h.plus and "cplus" or "colosseum"
end

local function save() return field and view or nil end

-- fill the view from a field that just opened; false = not ready yet
function M.fill(v, h, f)
  v.game = M.gameOf(h)
  if v.game == "xd" then
    local st = require("src.xd.XdState").current
    if not st then return false end
    v.xd, v.st, v.doc, v.shadows = st, st, false, false
    ownAll(st) -- ach4
  else
    local shop = f.scripts and f.scripts.shop
    if not (f.flags and f.flags.v and shop and shop.st) then return false end
    v.xd, v.flags, v.st = false, f.flags.v, shop.st
    local store = h.plus and h.plus.store
    if h.plus and not (store and store.doc) then return false end
    v.doc = store and store.doc or false
    if not v.shadows then
      local ok, t = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Shadow22Import").PATH)
      v.shadows = ok and type(t) == "table" and t.flags or false
    end
  end
  local okC, card = pcall(function() return require("src.colosseum.field.FieldCard").get(f) end)
  v.tid = okC and card and card.tid or nil
  v.slot = h.plus and h.plus.slot or nil -- achsave1
  return true
end

local function presence(v)
  local n = badges(v)
  A.presence(Lists.get(v.game).name .. (n > 0 and (n == 1 and " - 1 badge" or (" - %d badges"):format(n)) or ""))
end

local function look()
  local g = host.game
  local f = g and g.mode == "field" and g.screen or nil
  if f == field then
    -- the live tables can be swapped under the same field (a reload)
    if f and view.game ~= "xd" then
      local shop = f.scripts and f.scripts.shop
      if shop and shop.st then view.st = shop.st end
      if f.flags then view.flags = f.flags.v end
      if host.plus and host.plus.store then view.doc = host.plus.store.doc end
    elseif f then -- ach4
      local st = require("src.xd.XdState").current
      if st then
        view.xd, view.st = st, st
        OWN.at = (OWN.at + 1) % (PLACES - 1)
        M.ownScan(st, OWN.at)
      end
    end
    return
  end
  field = nil
  if not f or not M.fill(view, host, f) then return end
  field = f
  if host.plus and host.plus.editorOn then A.casual("dev tools") end
  A.saveLoaded()
  presence(view)
end

local function begin() return A.begin(M.gameOf(host), { save = save, adapter = M.adapter }) end

-- on-screen buttons the popup keeps clear of (front/Touch13)
local function touchBoxes(out)
  local IN = package.loaded["src.colosseum.front.Input13"]
  local cur = IN and IN.current
  local t = cur and cur.touch
  if not (t and t.wants and t.wants()) then return end
  for _, c in pairs(t:layout()) do
    if type(c) == "table" and c.cx and c.cy and c.w and c.h then
      out[#out + 1] = { x = c.cx - c.w / 2, y = c.cy - c.h / 2, w = c.w, h = c.h }
    end
  end
end

function M.install(h)
  host, field, wait, view.shadows = h, nil, 0, false
  if not Lists.FILES[M.gameOf(h)] then return false end
  begin()
  require("src.achievements.Overlay").extraBoxes = touchBoxes
  local update = h.update
  h.update = function(self, dt)
    update(self, dt)
    if self ~= host or self.quitting then return end
    wait = wait - 1
    if wait <= 0 then wait = M.POLL; pcall(look) end
  end
  local quit = h.quit
  h.quit = function(self, ...)
    if self == host then
      A.leave()
      host, field = nil, nil
      view.flags, view.st, view.doc, view.xd, view.shadows = {}, {}, false, false, false
      require("src.achievements.Overlay").extraBoxes = nil
    end
    return quit(self, ...)
  end
  return true
end

------------------------------------------------------------------ OPTIONS

function M.progressText()
  local S = A.session()
  if not (S and A.enabled()) then return "-" end
  return A.count()
end

function M.setEnabled(on)
  local SaveData = require("src.core.SaveData")
  local opts = SaveData.loadOptions()
  A.setEnabled(on, opts)
  SaveData.saveOptions(opts)
  if not on then A.leave()
  elseif host and not A.session() and begin() then field, wait = nil, 0 end
end

-- the sticks are read by polling (PadInput41), past the list's own input: off
-- while it is open
function M.openList()
  local O = require("src.achievements.Overlay")
  local h = host
  if not h or O.isOpen() then return false end
  local before = h.rawPadOwner
  if not O.openList(function() h.rawPadOwner = before end) then return false end
  h.rawPadOwner = before or "achievements"
  return true
end

-- the rows live in the options document's own schema; the switch itself is the
-- launcher-wide one, so the row always shows that
local ON_OFF = { [false] = "OFF", [true] = "ON" }
function M.optionRows(S)
  local rows = {
    { section = "TEXT & GAMEPLAY", id = "achievements", label = "ACHIEVEMENTS", values = { false, true }, labels = ON_OFF, works = true,
      note = "Unlock achievements while you play. The list is here and in the launcher.",
      live = function() return A.enabled() end, run = function() M.setEnabled(not A.enabled()) end },
    { section = "TEXT & GAMEPLAY", id = "achievementList", label = "ACHIEVEMENT LIST", values = { "open" }, works = true,
      labels = setmetatable({}, { __index = function() return M.progressText() end }),
      note = "See every achievement of this game and how far along you are.",
      live = function() return "open" end, run = function() M.openList() end },
  }
  for _, e in ipairs(rows) do S.SCHEMA[#S.SCHEMA + 1] = e end
end

-- a real GameCube save was written into the port's files: casual from now on
function M.imported(game, tid)
  return A.markSave(game, M.saveId(game, tid), "imported")
end

return M
