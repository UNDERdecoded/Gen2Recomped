-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CONTENT: load, validate and hot-reload the + data.
--
-- The data is ORIGINAL Lua in the repo (src/colosseum/plus/data/). Nothing in
-- it comes from the disc: rooms, characters and items of the game are named
-- by reference (a room archive name such as "M1_out", a character table row,
-- an item id) and resolved at run time from the player's own imported cache.
--
-- data/manifest.lua   { format = 1, files = { "quests/x.lua", ... } }
-- every listed file returns ONE record, by kind:
--   chapter     { kind, id, title, gate = { story = n } | { flag = "ns.x" }, quests = { ids } }
--   quest       { kind, id, title, placeholder?, flags = { names }, vars = { names },
--                 steps = { { id, text = "text key" } }, scripts = { name = function(p) end } }
--   text        { kind, lang = "en", ns = "<quest id>", lines = { key = "line" | { "line", ... } } }
--   overlay     { kind, room = "<disc room name>", npcs, triggers, doors, props }
--   room        { kind, id = "plus:<name>", base = "<disc room name>", title,
--                 entries = { {x,y,z,f} | { base = k } (the base room's entry k, by reference) },
--                 npcs, triggers, doors, props }   (geometry + collision of `base` BY REFERENCE)
--   trainers    { kind, ns, list = { { id, name = "text key", mons = { { species, level, moves?, nature?, gender? } },
--                 model = "<disc trainer battle model>"?, ai = <disc trainer row: its AI profile>?,
--                 stage = "<disc battle stage>"?, double = bool?, prize = n?, lose = "whiteout" | "continue"?,
--                 intro / after / beaten = "text key"? } } }   (round 2: real battles, PlusBattle)
--   encounters  { kind, ns, tables = { { id, mons = { { species, min, max, weight } }, stage?, double?, flee? } } }
--   models      { kind, list = { { id, file = "models/<name>.glb", scale?, loop?, title? } } }   (round 4: ORIGINAL
--                 Blender models, PlusModelImport -> .cmdl / .canm; a prop or npc names one as model = "plus:<id>")
-- round 3: quest  offer = cond (journal lists it before it starts), offerHint, type = main|side|board,
--                 where = { room, x?, z?, label? } (quest / step: journal + world map), mails = { { id, from,
--                 subject, body, when } } (PlusMail);  trainer  rematch = { when?, daily?, levels?, mons?, max?,
--                 prize?, intro / after / beaten? };  encounter mon  catch = n (only without the import's rates);
--                 overlay  removed = { ids } (an editor file: repo entities it deleted; dev files MERGE by id);
--                 zone  stage = "<battle stage>"
-- round 7 (COLOSSEUM_PLUS.md 16.5): hms  { kind, list = { { id, move, badge, title = "text key", obstacle,
--                 learn = { types = { type ids } }? } } }   (badge order, 8 field moves)
--                 gym  { kind, id, order, title, type, place = "<disc room>", room = "plus:<id>", gate = cond?,
--                 badge = { name = "text key", color = { r, g, b } }, hm = "<hm id>", leader = "ns.trainer",
--                 trainers = { "ns.trainer", ... }, levels = { min, max }, hmQuest = "<quest id>"? }  (the HM comes
--                 from that NPC MAIN QUEST, never from the leader - user decision 2026-12-16; `hm` = the HM whose
--                 field use the badge allows)
--                 room / overlay  obstacles = { { id, kind = crack|boulder|switch|gate|climb|water|deep|sign, x, y, z,
--                 f?, w?, d?, r?, item?, n?, wild = "ns.table"?, chance?, opens = "<gate id>"?, flag = "ns.name"?,
--                 look = "text key"?, when = cond? } }, dark = { radius?, flash? } | true,
--                 ground = { kind = hall|canyon|cave, x0, z0, x1, z1, walls = { { x0, z0, x1, z1, h? } }, plates? }
-- entities (overlay / room):
--   npc     { id, char = <character table row> | model = "plus:<id>" (round 4), x, y, z, f, talk = "ns.script", when = cond,
--             name = "ns.key" (speaker plate), face = { species = n }?, trainer = "ns.id", sight = units }
--   trigger { id, x, y, z, w, d, h = half sizes, script = "ns.script", once = bool, when = cond }
--   door    { id, x, y, z, r, to = { room = "<disc room | plus:id>", entry = n }, when = cond }
--   prop    { id, model = "<cache model name>", x, y, z, f, solid = bool, when = cond }
--   zone    { id, x, y, z, w, d, h = half sizes, table = "ns.encounter table", rate = 0..1 per roll, when }
--   cond    { flag = "ns.name", is = true|false }  or  { story = n } (story point at least n)
--
-- Data files run in a sandbox (no io / os / require / love / load*), so a
-- file can define the scripts its quest runs; scripts get PlusScript's api.

local M = {}

M.FORMAT = 1
M.BASE = "src/colosseum/plus/data/"
M.KINDS = { roadmore = true, chapter = true, quest = true, text = true, overlay = true, room = true, trainers = true, encounters = true, models = true,
  hms = true, gym = true, moves = true } -- round 7; round 9: moves (COLOSSEUM+ moves, 16.6)
M.MODEL_FILE = "^models/[%w_]+%.glb$" -- round 4
M.ENTITY_LISTS = { "npcs", "triggers", "doors", "props", "zones", "obstacles" } -- round 7: + field obstacles
M.OBSTACLE_KINDS = { crack = true, boulder = true, switch = true, gate = true, climb = true, water = true, deep = true, sign = true, shaft = true, lever = true, turn = true, lantern = true, lift = true, ice = true, fan = true, vent = true } -- round 11: ice / fan / vent (hm/HmGym11) -- round 8: shaft (an underwater light shaft: SURFACE); round 9: lever / turn (rail turntables)
do local okP, P14 = pcall(require, "src.colosseum.plus.puzzle.Puzzle14"); if okP then for k in pairs(P14.KINDS) do M.OBSTACLE_KINDS[k] = true end end end -- plus14: type puzzles + gym mechanics (puzzle/Puzzle14)
M.OBSTACLE_KINDS.crevice, M.OBSTACLE_KINDS.stepslot = true, true -- strength34: STRENGTH crevices / broken-stair slots (hm/Strength34)
M.OBSTACLE_KINDS.relay, M.OBSTACLE_KINDS.jet = true, true -- ranger3: the ranger obstacles (a dead machine SPARK powers, a burst pipe FREEZE plugs; plus/ranger/RangerObstacles)
M.OBSTACLE_KINDS.woodbar = true -- roadkit1: trees across a way a POKeMON chops down (road/RoadMore1)
M.OBSTACLE_KINDS.bramble = true -- ranger4: a dry thorn thicket BURN clears (plus/ranger/RangerObstacles)
M.GROUND_KINDS = { hall = true, canyon = true, cave = true }
M.ID_PATTERN = "^[%a_][%w_]*$"
M.POLL = 1.0 -- seconds between hot-reload checks

-- ---- file access (love.filesystem in the app, io in plain-Lua tests) -----------------
function M.defaultFs()
  local lf = love and love.filesystem
  if lf and lf.read then
    return {
      read = function(p) local ok, s = pcall(lf.read, p); return ok and type(s) == "string" and s or nil end,
      mtime = function(p) local i = lf.getInfo(p); return i and i.modtime or nil end,
      list = function(dir) return lf.getDirectoryItems(dir) or {} end,
    }
  end
  return {
    read = function(p) local f = io.open(p, "rb"); if not f then return nil end; local s = f:read("*a"); f:close(); return s end,
    mtime = function() return nil end,
    list = function() return {} end,
  }
end

-- the sandbox every data file runs in (round 2: PlusSandbox - copies of the
-- libraries, a pcall that cannot swallow a tripped budget)
function M.sandbox() return require("src.colosseum.plus.PlusSandbox").env() end

-- round 2: every data file is INSTRUMENTED (PlusSandbox): a loop at its top
-- level or in any of its scripts can no longer freeze the game
local function loadChunk(src, name, env)
  return require("src.colosseum.plus.PlusSandbox").run(src, name, env)
end

-- ---- validation --------------------------------------------------------------------
local V = {}
V.__index = V
local function newV(file) return setmetatable({ file = file, errors = {}, warnings = {} }, V) end
function V:err(path, msg) self.errors[#self.errors + 1] = ("%s: %s: %s"):format(self.file, path, msg) end
function V:warn(path, msg) self.warnings[#self.warnings + 1] = ("%s: %s: %s"):format(self.file, path, msg) end
function V:num(t, k, path, opt)
  local v = t[k]
  if v == nil and opt then return end
  if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then self:err(path .. "." .. k, "a number is needed") end
end
function V:str(t, k, path, opt, pat)
  local v = t[k]
  if v == nil and opt then return end
  if type(v) ~= "string" or v == "" then self:err(path .. "." .. k, "a string is needed"); return end
  if pat and not v:match(pat) then self:err(path .. "." .. k, ("%q does not match %s"):format(v, pat)) end
end

local REF = "^[%a_][%w_]*%.[%a_][%w_]*$"
M.REF_PATTERN = REF

function V:cond(c, path)
  if c == nil then return end
  if type(c) ~= "table" then self:err(path, "a condition is a table"); return end
  if c.all ~= nil or c.any ~= nil then
    -- round 8: compound conditions (plus/PlusCond)
    local l = c.all or c.any
    if type(l) ~= "table" or #l == 0 then self:err(path, "all / any = { conditions }") return end
    for i, sub in ipairs(l) do self:cond(sub, ("%s.%s[%d]"):format(path, c.all and "all" or "any", i)) end
  elseif c.credits ~= nil then
    if type(c.credits) ~= "boolean" then self:err(path .. ".credits", "true or false") end
  elseif c.visited ~= nil then self:str(c, "visited", path)
  elseif c.badges ~= nil then self:num(c, "badges", path)
  elseif c.discFlag ~= nil then self:num(c, "discFlag", path)
  elseif c.flag ~= nil then
    self:str(c, "flag", path, false, REF)
    if c.is ~= nil and type(c.is) ~= "boolean" then self:err(path .. ".is", "true or false") end
  elseif c.story ~= nil then self:num(c, "story", path)
  elseif c.dev ~= nil then -- polish6: developer-only content (PlusCond)
    if type(c.dev) ~= "boolean" then self:err(path .. ".dev", "true or false") end
  elseif c.clock ~= nil or c.phase ~= nil or c.raid ~= nil then local e = require("src.colosseum.plus.daynight.DayClock").validate(c); if e then self:err(path, e) end -- daynight1: clock / phase / raid conditions
  else self:err(path, "a condition needs flag, story, all, any, credits, visited, badges, discFlag or dev") end
end

-- round 3: a place { room = "<disc room | plus:id>", x, z, label = "text key"? }
function V:where(w, path)
  if type(w) ~= "table" then self:err(path, "{ room, x, z, label? }"); return end
  self:str(w, "room", path); self:num(w, "x", path, true); self:num(w, "z", path, true); self:str(w, "label", path, true)
end

-- round 7: an original-geometry room (hm/HmGround) and a dark room's circle
function V:ground(gd, path)
  if gd == nil then return end
  if type(gd) ~= "table" then self:err(path, "a table"); return end
  if not M.GROUND_KINDS[gd.kind] then self:err(path .. ".kind", "hall, canyon or cave") end
  for _, k in ipairs({ "x0", "z0", "x1", "z1" }) do self:num(gd, k, path) end
  if type(gd.x0) == "number" and type(gd.x1) == "number" and gd.x0 >= gd.x1 then self:err(path, "x0 < x1") end
  if type(gd.z0) == "number" and type(gd.z1) == "number" and gd.z0 >= gd.z1 then self:err(path, "z0 < z1") end
  for i, w in ipairs(type(gd.walls) == "table" and gd.walls or {}) do
    if type(w) ~= "table" or type(w[1]) ~= "number" or type(w[2]) ~= "number" or type(w[3]) ~= "number" or type(w[4]) ~= "number" or w[1] >= w[3] or w[2] >= w[4] then
      self:err(("%s.walls[%d]"):format(path, i), "{ x0, z0, x1, z1, h? } with x0 < x1, z0 < z1")
    end
  end
  -- round 9 (the game's interiors): the open south side { h?, gaps = { { x0, x1 } }, porch? } | true | false
  if gd.south ~= nil and gd.south ~= true and gd.south ~= false then
    if type(gd.south) ~= "table" then self:err(path .. ".south", "true, false or { h, gaps, porch }") else
      self:num(gd.south, "h", path .. ".south", true); self:num(gd.south, "porch", path .. ".south", true)
      for i, g in ipairs(type(gd.south.gaps) == "table" and gd.south.gaps or {}) do
        if type(g) ~= "table" or type(g[1]) ~= "number" or type(g[2]) ~= "number" or g[1] >= g[2] then self:err(("%s.south.gaps[%d]"):format(path, i), "{ x0, x1 } with x0 < x1") end
      end
    end
  end
  -- round 9: ramps / stairs { x0, z0, x1, z1, h0, h1, axis = "z" | "x" }
  for i, r in ipairs(type(gd.ramps) == "table" and gd.ramps or {}) do
    if type(r) ~= "table" or type(r[1]) ~= "number" or type(r[2]) ~= "number" or type(r[3]) ~= "number" or type(r[4]) ~= "number" or r[1] >= r[3] or r[2] >= r[4]
      or (r.axis ~= nil and r.axis ~= "x" and r.axis ~= "z") then
      self:err(("%s.ramps[%d]"):format(path, i), "{ x0, z0, x1, z1, h0, h1, axis = x | z } with x0 < x1, z0 < z1")
    end
  end
  -- round 9: raised levels (ROCK CLIMB ledges) { x0, z0, x1, z1, h }
  for i, l in ipairs(type(gd.levels) == "table" and gd.levels or {}) do
    if type(l) ~= "table" or type(l[1]) ~= "number" or type(l[2]) ~= "number" or type(l[3]) ~= "number" or type(l[4]) ~= "number" or l[1] >= l[3] or l[2] >= l[4] or (l[5] ~= nil and (type(l[5]) ~= "number" or l[5] <= 0)) then
      self:err(("%s.levels[%d]"):format(path, i), "{ x0, z0, x1, z1, h > 0 } with x0 < x1, z0 < z1")
    end
  end
  -- round 8: the curated ORRE LOOK (hm/HmDress): { floor, wall, band?, trim?, plate? } each
  -- { room = "<disc room>", mat = n, px = { x, y, w, h }, tile = u, h = u? } - references only
  if gd.dress ~= nil then
    if type(gd.dress) ~= "table" then self:err(path .. ".dress", "a table") else
      if not (gd.dress.floor and gd.dress.wall) then self:err(path .. ".dress", "floor and wall are needed") end
      for k, s in pairs(gd.dress) do
        local p = path .. ".dress." .. tostring(k)
        if not M.DRESS_SURFACES[k] then self:err(p, "floor, wall, band, trim or plate")
        elseif type(s) ~= "table" then self:err(p, "a table")
        else
          self:str(s, "room", p); self:num(s, "mat", p); self:num(s, "tile", p, true); self:num(s, "h", p, true)
          if type(s.room) == "string" and s.room:sub(1, 5) == "plus:" then self:err(p .. ".room", "a disc room") end
          local px = s.px
          if px ~= nil and (type(px) ~= "table" or #px ~= 4 or type(px[3]) ~= "number" or type(px[4]) ~= "number" or px[3] <= 0 or px[4] <= 0) then
            self:err(p .. ".px", "{ x, y, w, h } texels, w and h > 0")
          end
          if type(s.tile) == "number" and s.tile <= 0 then self:err(p .. ".tile", "> 0") end
        end
      end
    end
  end
end
M.DRESS_SURFACES = { floor = true, wall = true, band = true, trim = true, plate = true }

function V:entities(rec, path)
  local seen = {}
  for _, list in ipairs(M.ENTITY_LISTS) do
    local l = rec[list]
    if l ~= nil and type(l) ~= "table" then self:err(path .. "." .. list, "a list is needed") end
    for i, e in ipairs(type(l) == "table" and l or {}) do
      local p = ("%s.%s[%d]"):format(path, list, i)
      if type(e) ~= "table" then self:err(p, "an entity is a table") else
        self:str(e, "id", p, false, M.ID_PATTERN)
        if type(e.id) == "string" then
          if seen[e.id] then self:err(p .. ".id", "duplicate id " .. e.id) end
          seen[e.id] = true
        end
        self:num(e, "x", p); self:num(e, "y", p); self:num(e, "z", p)
        self:num(e, "f", p, true)
        self:cond(e.when, p .. ".when")
        if list == "npcs" then
          if e.model ~= nil then self:str(e, "model", p, false, "^plus:[%a_][%w_]*$") else self:num(e, "char", p) end -- round 4: a + model person
          self:str(e, "talk", p, true, REF)
          self:str(e, "trainer", p, true, REF)
          self:str(e, "name", p, true, REF)
          self:num(e, "sight", p, true)
          if e.face ~= nil and (type(e.face) ~= "table" or type(e.face.species) ~= "number") then self:err(p .. ".face", "{ species = n }") end
        elseif list == "triggers" then
          self:num(e, "w", p); self:num(e, "d", p); self:num(e, "h", p, true)
          self:str(e, "script", p, false, REF)
          if e.once ~= nil and type(e.once) ~= "boolean" then self:err(p .. ".once", "true or false") end
        elseif list == "doors" then
          self:num(e, "r", p, true)
          if type(e.to) ~= "table" then self:err(p .. ".to", "a destination { room, entry } is needed") else
            self:str(e.to, "room", p .. ".to")
            self:num(e.to, "entry", p .. ".to", true)
          end
          -- round 8: the game's own door model on a + door (hm/HmDoor): { room, set, x?, y?, z?, f? }
          if e.look ~= nil then
            if type(e.look) ~= "table" then self:err(p .. ".look", "{ room, set, x, y, z, f }") else
              self:str(e.look, "room", p .. ".look"); self:num(e.look, "set", p .. ".look")
              for _, k in ipairs({ "x", "y", "z", "f" }) do self:num(e.look, k, p .. ".look", true) end
            end
          end
        elseif list == "props" then
          if e.piece ~= nil then self:str(e, "piece", p, false, "^[%a_][%w_]*%.[%a_][%w_]*$"); self:num(e, "scale", p, true) else -- assets1: a library piece
          self:str(e, "model", p)
          end -- assets1
        elseif list == "zones" then
          self:num(e, "w", p); self:num(e, "d", p); self:num(e, "h", p, true)
          self:str(e, "table", p, false, REF)
          self:num(e, "rate", p, true)
          if type(e.rate) == "number" and (e.rate < 0 or e.rate > 1) then self:err(p .. ".rate", "0..1 (a chance per roll)") end
          self:str(e, "stage", p, true) -- round 3: a battle stage for this zone (the editor's stage picker)
        elseif list == "obstacles" then -- round 7
          if not M.OBSTACLE_KINDS[e.kind] then self:err(p .. ".kind", "crack, boulder, switch, gate, climb, water, deep, sign, shaft, lever, turn, lantern, lift, ice, fan or vent") end
          self:num(e, "h", p, true); self:num(e, "rot", p, true)
          if e.turns ~= nil and type(e.turns) ~= "table" then self:err(p .. ".turns", "a list of turntable ids") end
          if e.toggles ~= nil and type(e.toggles) ~= "table" then self:err(p .. ".toggles", "a list of gate ids") end
          self:num(e, "w", p, true); self:num(e, "d", p, true); self:num(e, "r", p, true); self:num(e, "item", p, true); self:num(e, "n", p, true)
          self:num(e, "chance", p, true)
          self:str(e, "wild", p, true, REF); self:str(e, "opens", p, true, M.ID_PATTERN); self:str(e, "flag", p, true, REF); self:str(e, "look", p, true, REF)
          do local okP, P14 = pcall(require, "src.colosseum.plus.puzzle.Puzzle14"); if okP then pcall(P14.validate, e, function(k, why) self:err(p .. "." .. k, why) end) end end -- plus14
        end
      end
    end
  end
end

-- one record (a file's return value)
function M.validate(rec, file)
  local v = newV(file or "?")
  if type(rec) ~= "table" then v:err("file", "returns no table"); return v end
  if not M.KINDS[rec.kind] then v:err("kind", "unknown kind " .. tostring(rec.kind)); return v end
  local k = rec.kind
  if k == "roadmore" then require("src.colosseum.plus.road.RoadMore1").validate(rec, v); return v end -- roadkit1: data/roadmore/<road>.lua
  if k == "chapter" then
    v:str(rec, "id", "chapter", false, M.ID_PATTERN); v:str(rec, "title", "chapter")
    if rec.gate ~= nil then v:cond(rec.gate, "chapter.gate") end
  elseif k == "quest" then
    v:str(rec, "id", "quest", false, M.ID_PATTERN); v:str(rec, "title", "quest")
    for _, list in ipairs({ "flags", "vars" }) do
      for i, n in ipairs(rec[list] or {}) do
        if type(n) ~= "string" or not n:match(M.ID_PATTERN) then v:err(("quest.%s[%d]"):format(list, i), "a name is needed") end
      end
    end
    if rec.scripts ~= nil and type(rec.scripts) ~= "table" then v:err("quest.scripts", "a table of functions") end
    if rec.speakers ~= nil and type(rec.speakers) ~= "table" then v:err("quest.speakers", "a table") end
    for sid, sp in pairs(type(rec.speakers) == "table" and rec.speakers or {}) do
      local p = "quest.speakers." .. tostring(sid)
      if type(sid) ~= "string" or not sid:match(M.ID_PATTERN) then v:err(p, "bad speaker id") end
      if type(sp) ~= "table" then v:err(p, "a table") else
        v:str(sp, "name", p, true); v:str(sp, "npc", p, true)
        if sp.face ~= nil and (type(sp.face) ~= "table" or type(sp.face.species) ~= "number") then v:err(p .. ".face", "{ species = n }") end
      end
    end
    for name, fn in pairs(rec.scripts or {}) do
      if type(name) ~= "string" or not name:match(M.ID_PATTERN) then v:err("quest.scripts", "bad script name " .. tostring(name)) end
      if type(fn) ~= "function" then v:err("quest.scripts." .. tostring(name), "a function is needed") end
    end
    for i, s in ipairs(rec.steps or {}) do
      if type(s) ~= "table" then v:err(("quest.steps[%d]"):format(i), "a table") else
        v:str(s, "id", ("quest.steps[%d]"):format(i), false, M.ID_PATTERN)
        v:str(s, "text", ("quest.steps[%d]"):format(i), true)
        if s.where ~= nil then v:where(s.where, ("quest.steps[%d].where"):format(i)) end
      end
    end
    -- round 3: when the journal lists the quest before it starts (offer), where its
    -- people stand (where: world map marker + journal), mails its givers send
    if rec.offer ~= nil then v:cond(rec.offer, "quest.offer") end
    if rec.where ~= nil then v:where(rec.where, "quest.where") end
    if rec.type ~= nil and rec.type ~= "main" and rec.type ~= "side" and rec.type ~= "board" then v:err("quest.type", '"main", "side" or "board"') end
    for i, m in ipairs(type(rec.mails) == "table" and rec.mails or {}) do
      local p = ("quest.mails[%d]"):format(i)
      if type(m) ~= "table" then v:err(p, "a table") else
        v:str(m, "id", p, false, M.ID_PATTERN); v:str(m, "from", p); v:str(m, "subject", p); v:str(m, "body", p)
        if m.when ~= nil then v:cond(m.when, p .. ".when") end
      end
    end
    if rec.mails ~= nil and type(rec.mails) ~= "table" then v:err("quest.mails", "a list") end
  elseif k == "text" then
    v:str(rec, "lang", "text", false, "^%a%a$"); v:str(rec, "ns", "text", false, M.ID_PATTERN)
    if type(rec.lines) ~= "table" then v:err("text.lines", "a table is needed") end
    for key, s in pairs(type(rec.lines) == "table" and rec.lines or {}) do
      local p = "text.lines." .. tostring(key)
      if type(key) ~= "string" or not (key:match("^[%a_][%w_%.]*$") or key:match("^[%a_][%w_%.]*@pre%d+$")) then v:err(p, "bad key") end -- fix-plus 1: "@pre<flag>" story variants (PlusStoryText)
      if type(s) == "table" then
        for i, l in ipairs(s) do if type(l) ~= "string" then v:err(p .. "[" .. i .. "]", "a string") end end
        if #s == 0 then v:err(p, "an empty line list") end
      elseif type(s) ~= "string" then v:err(p, "a string or a list of strings") end
    end
  elseif k == "overlay" then
    v:str(rec, "room", "overlay")
    if rec.removed ~= nil then
      if type(rec.removed) ~= "table" then v:err("overlay.removed", "a list of entity ids") end
      for i, id in ipairs(type(rec.removed) == "table" and rec.removed or {}) do
        if type(id) ~= "string" or not id:match(M.ID_PATTERN) then v:err(("overlay.removed[%d]"):format(i), "an entity id") end
      end
    end
    if type(rec.room) == "string" and rec.room:sub(1, 5) == "plus:" then v:err("overlay.room", "an overlay names a disc room (plus rooms carry their own entities)") end
    v:entities(rec, "overlay")
    if rec.ground ~= nil then v:err("overlay.ground", "an overlay keeps its disc room's geometry") end
    if rec.dark ~= nil and type(rec.dark) ~= "table" and rec.dark ~= true then v:err("overlay.dark", "true or { radius, flash }") end
    if rec.fog ~= nil and type(rec.fog) ~= "table" and rec.fog ~= true then v:err("overlay.fog", "true or { radius, density }") end -- round 9: DEFOG
  elseif k == "room" then
    v:str(rec, "id", "room", false, "^plus:[%a_][%w_]*$"); v:str(rec, "base", "room"); v:str(rec, "title", "room", true)
    if type(rec.entries) ~= "table" or #rec.entries == 0 then v:err("room.entries", "at least one entry point { x, y, z, f }") end
    for i, e in ipairs(type(rec.entries) == "table" and rec.entries or {}) do
      local byRef = type(e) == "table" and type(e.base) == "number"
      if not byRef and (type(e) ~= "table" or type(e[1]) ~= "number" or type(e[2]) ~= "number" or type(e[3]) ~= "number") then
        v:err(("room.entries[%d]"):format(i), "{ x, y, z, f } or { base = <the base room's entry> }")
      end
    end
    v:entities(rec, "room")
    v:ground(rec.ground, "room.ground") -- round 7
    if rec.dark ~= nil and type(rec.dark) ~= "table" and rec.dark ~= true then v:err("room.dark", "true or { radius, flash }") end
    if rec.fog ~= nil and type(rec.fog) ~= "table" and rec.fog ~= true then v:err("room.fog", "true or { radius, density }") end -- round 9: DEFOG
    if rec.kitDoors ~= nil and rec.kitDoors ~= "near" and rec.kitDoors ~= "open" then v:err("room.kitDoors", '"near" or "open"') end
    -- round 6: a road segment (road/RoadNet.validate: ends, curve, chunks, stops, biomes, road events)
    if rec.segment ~= nil then
      local okN, Net = pcall(require, "src.colosseum.plus.road.RoadNet")
      if okN then for _, e in ipairs(Net.validate(rec)) do v:err("room.segment", e) end end
    end
  elseif k == "trainers" then
    v:str(rec, "ns", "trainers", false, M.ID_PATTERN)
    for i, t in ipairs(rec.list or {}) do
      local p = ("trainers.list[%d]"):format(i)
      v:str(t, "id", p, false, M.ID_PATTERN); v:str(t, "name", p)
      v:str(t, "model", p, true); v:str(t, "stage", p, true); v:num(t, "ai", p, true); v:num(t, "prize", p, true)
      for _, k in ipairs({ "intro", "after", "beaten" }) do v:str(t, k, p, true) end
      if t.double ~= nil and type(t.double) ~= "boolean" then v:err(p .. ".double", "true or false") end
      if t.lose ~= nil and t.lose ~= "whiteout" and t.lose ~= "continue" then v:err(p .. ".lose", '"whiteout" or "continue"') end
      -- round 3: a rematch once beaten { when = cond?, levels = +n?, mons = {...}?, prize?, max?, intro / after / beaten? }
      if t.rematch ~= nil then
        local r = t.rematch
        if type(r) ~= "table" then v:err(p .. ".rematch", "a table") else
          if r.when ~= nil then v:cond(r.when, p .. ".rematch.when") end
          v:num(r, "levels", p .. ".rematch", true); v:num(r, "prize", p .. ".rematch", true); v:num(r, "max", p .. ".rematch", true)
          for _, k in ipairs({ "intro", "after", "beaten" }) do v:str(r, k, p .. ".rematch", true) end
          if r.mons ~= nil and (type(r.mons) ~= "table" or #r.mons == 0 or #r.mons > 6) then v:err(p .. ".rematch.mons", "1 to 6 POKeMON") end
        end
      end
      if type(t.mons) ~= "table" or #t.mons == 0 or #t.mons > 6 then v:err(p .. ".mons", "1 to 6 POKeMON") end
      for j, m in ipairs(type(t.mons) == "table" and t.mons or {}) do
        local q = ("%s.mons[%d]"):format(p, j)
        v:num(m, "species", q); v:num(m, "level", q)
        if type(m.level) == "number" and (m.level < 1 or m.level > 100) then v:err(q .. ".level", "1-100") end
      end
    end
  elseif k == "models" then -- round 4: original .glb models (PlusModelImport)
    if type(rec.list) ~= "table" or #rec.list == 0 then v:err("models.list", "at least one model") end
    for i, m in ipairs(type(rec.list) == "table" and rec.list or {}) do
      local p = ("models.list[%d]"):format(i)
      if type(m) ~= "table" then v:err(p, "a table") else
        v:str(m, "id", p, false, M.ID_PATTERN); v:str(m, "file", p, false, M.MODEL_FILE); v:num(m, "scale", p, true); v:str(m, "title", p, true)
        if type(m.scale) == "number" and (m.scale <= 0 or m.scale > 100) then v:err(p .. ".scale", "0 < scale <= 100") end
        if m.loop ~= nil and type(m.loop) ~= "boolean" then v:err(p .. ".loop", "true or false") end
      end
    end
  elseif k == "moves" then -- round 9: + moves { id, num = 0x200.., name, type, power, acc, pp, effect, chance?, anim = disc move }
    if type(rec.list) ~= "table" or #rec.list == 0 then v:err("moves.list", "at least one move") end
    for i, m in ipairs(type(rec.list) == "table" and rec.list or {}) do
      local p = ("moves.list[%d]"):format(i)
      if type(m) ~= "table" then v:err(p, "a table") else
        v:str(m, "id", p, false, M.ID_PATTERN); v:str(m, "name", p)
        for _, kk in ipairs({ "num", "type", "power", "acc", "pp", "effect", "anim" }) do v:num(m, kk, p) end
        if type(m.num) == "number" and (m.num < 0x200 or m.num > 0x2FF) then v:err(p .. ".num", "0x200..0x2FF (above the disc's move table)") end
      end
    end
  elseif k == "hms" then -- round 7: the field moves in badge order
    if type(rec.list) ~= "table" or #rec.list == 0 then v:err("hms.list", "at least one HM") end
    for i, h in ipairs(type(rec.list) == "table" and rec.list or {}) do
      local p = ("hms.list[%d]"):format(i)
      if type(h) ~= "table" then v:err(p, "a table") else
        v:str(h, "id", p, false, M.ID_PATTERN); v:str(h, "title", p); v:num(h, "badge", p); v:str(h, "obstacle", p, true)
        if type(h.move) ~= "number" and not (type(h.move) == "string" and h.move:match("^plus:[%a_][%w_]*$")) then v:err(p .. ".move", "a disc move id or \"plus:<id>\"") end
        if type(h.badge) == "number" and (h.badge < 1 or h.badge > 8) then v:err(p .. ".badge", "1-8") end
        if h.learn ~= nil and (type(h.learn) ~= "table" or (h.learn.types ~= nil and type(h.learn.types) ~= "table")) then v:err(p .. ".learn", "{ types = { ... } }") end
      end
    end
  elseif k == "gym" then -- round 7
    v:str(rec, "id", "gym", false, M.ID_PATTERN); v:str(rec, "title", "gym"); v:num(rec, "order", "gym"); v:str(rec, "type", "gym")
    v:str(rec, "room", "gym", false, "^plus:[%a_][%w_]*$"); v:str(rec, "place", "gym", true); v:str(rec, "hm", "gym"); v:str(rec, "leader", "gym", false, REF)
    if rec.gate ~= nil then v:cond(rec.gate, "gym.gate") end
    if type(rec.order) == "number" and (rec.order < 1 or rec.order > 8) then v:err("gym.order", "1-8") end
    if type(rec.badge) ~= "table" then v:err("gym.badge", "{ name, color }") else v:str(rec.badge, "name", "gym.badge") end
    if type(rec.trainers) ~= "table" or #rec.trainers < 3 then v:err("gym.trainers", "at least 3 trainers (16.1)") end
    for i, t in ipairs(type(rec.trainers) == "table" and rec.trainers or {}) do
      if type(t) ~= "string" or not t:match(REF) then v:err(("gym.trainers[%d]"):format(i), "a trainer ref ns.id") end
    end
  elseif k == "encounters" then
    v:str(rec, "ns", "encounters", false, M.ID_PATTERN)
    for i, t in ipairs(rec.tables or {}) do
      local p = ("encounters.tables[%d]"):format(i)
      v:str(t, "id", p, false, M.ID_PATTERN)
      v:str(t, "stage", p, true)
      if type(t.mons) ~= "table" or #t.mons == 0 then v:err(p .. ".mons", "at least one POKeMON") end
      for j, m in ipairs(type(t.mons) == "table" and t.mons or {}) do
        local q = ("%s.mons[%d]"):format(p, j)
        v:num(m, "species", q); v:num(m, "min", q); v:num(m, "max", q); v:num(m, "weight", q, true)
        if type(m.min) == "number" and type(m.max) == "number" and m.min > m.max then v:err(q, "min > max") end
      end
    end
  end
  return v
end

-- ---- loading ------------------------------------------------------------------------
-- opts = { fs = {read, mtime, list}, base = dir, devDir = save-dir folder of editor overlays }
function M.load(opts)
  opts = opts or {}
  local fs = opts.fs or M.defaultFs()
  local base = opts.base or M.BASE
  local c = { quests = {}, chapters = {}, text = {}, overlays = {}, rooms = {}, trainers = {}, encounters = {}, models = {}, hms = {}, gyms = {}, moves = {},
    files = {}, errors = {}, warnings = {}, mtimes = {}, devOverlays = {}, devRooms = {}, repoOverlays = {} }
  local function addErr(e) c.errors[#c.errors + 1] = e end
  local manifestPath = base .. "manifest.lua"
  local msrc = fs.read(manifestPath)
  c.mtimes[manifestPath] = fs.mtime(manifestPath)
  if not msrc then addErr("manifest.lua: missing"); return c end
  local man, merr = loadChunk(msrc, "manifest.lua", {})
  if type(man) ~= "table" then addErr("manifest.lua: " .. tostring(merr or "returns no table")); return c end
  if man.format ~= M.FORMAT then addErr(("manifest.lua: format %s, this build reads %d"):format(tostring(man.format), M.FORMAT)); return c end
  c.manifest = man
  local function take(rec, file, fromDev)
    local v = M.validate(rec, file)
    for _, e in ipairs(v.errors) do addErr(e) end
    for _, w in ipairs(v.warnings) do c.warnings[#c.warnings + 1] = w end
    if #v.errors > 0 then return end
    local k = rec.kind
    rec._file = file
    if k == "quest" then
      if c.quests[rec.id] then addErr(file .. ": quest " .. rec.id .. " defined twice") else c.quests[rec.id] = rec end
    elseif k == "chapter" then c.chapters[#c.chapters + 1] = rec
    elseif k == "roadmore" then c.roadmore = c.roadmore or {}; if rec.all then for rd, q in pairs(rec.all) do q.road, q._file = rd, file; c.roadmore[#c.roadmore + 1] = q end else c.roadmore[#c.roadmore + 1] = rec end -- roadkit1
    elseif k == "text" then
      local l = c.text[rec.lang] or {}; c.text[rec.lang] = l
      local ns = l[rec.ns] or {}; l[rec.ns] = ns
      for key, s in pairs(rec.lines) do
        -- fix-plus 1: "<key>@pre<flag>" = the line before that disc story flag (PlusStoryText), filed apart
        local preBase, preFlag = require("src.colosseum.plus.PlusStoryText").split(key)
        if preBase then
          c.textPre = c.textPre or {}
          local pl = c.textPre[rec.lang] or {}; c.textPre[rec.lang] = pl
          local pn = pl[rec.ns] or {}; pl[rec.ns] = pn
          pn[preBase] = pn[preBase] or {}
          table.insert(pn[preBase], { flag = preFlag, s = s })
        else
          if ns[key] then addErr(("%s: text %s.%s defined twice"):format(file, rec.ns, key)) end
          ns[key] = s
        end
      end
    elseif k == "overlay" then
      if fromDev then c.devOverlays[rec.room] = rec
      else
        local o = c.overlays[rec.room]
        if not o then o = { room = rec.room, files = {} }; for _, l in ipairs(M.ENTITY_LISTS) do o[l] = {} end; c.overlays[rec.room] = o end
        o.files[#o.files + 1] = file
        for _, l in ipairs(M.ENTITY_LISTS) do for _, e in ipairs(rec[l] or {}) do o[l][#o[l] + 1] = e end end
      end
    elseif k == "room" and fromDev then c.devRooms[rec.id] = rec
    elseif k == "room" then
      if c.rooms[rec.id] then addErr(file .. ": room " .. rec.id .. " defined twice") else c.rooms[rec.id] = rec end
      pcall(function() require("src.colosseum.plus.legends.LegendShape").apply(rec) end) -- legends12: the legends rooms reshaped (organic floors, rock depth, levels: legends/LegendShape over polish/PolishShape)
      pcall(function() require("src.colosseum.plus.polish.PolishEdge").apply(rec) end) -- polish8: a camera-side edge record (polish/PolishEdge) -> southH, parapet, apron
    elseif k == "trainers" then for _, t in ipairs(rec.list or {}) do c.trainers[rec.ns .. "." .. t.id] = t end
    elseif k == "encounters" then for _, t in ipairs(rec.tables or {}) do c.encounters[rec.ns .. "." .. t.id] = t end
    elseif k == "moves" then -- round 9
      for _, m in ipairs(rec.list) do c.moves[#c.moves + 1] = m end
    elseif k == "hms" then -- round 7: one list, badge order
      for _, h in ipairs(rec.list) do c.hms[#c.hms + 1] = h end
      if rec.obey ~= nil then c.hmsObey = rec.obey end -- round 8 (D-G4): "traded" | "all"
      table.sort(c.hms, function(a, b) return a.badge < b.badge end)
    elseif k == "gym" then
      if c.gyms[rec.id] then addErr(file .. ": gym " .. rec.id .. " defined twice") else c.gyms[rec.id] = rec end
    elseif k == "models" then -- round 4: the .glb's mtime joins the hot-reload set
      for _, m in ipairs(rec.list) do
        if c.models[m.id] then addErr(file .. ": model " .. m.id .. " defined twice") else
          c.models[m.id] = m
          local gp = base .. m.file
          c.mtimes[gp] = fs.mtime(gp)
          if fs.read(gp) == nil then addErr(file .. ": model " .. m.id .. ": " .. m.file .. " is missing") end
        end
      end
    end
  end
  for _, rel in ipairs(type(man.files) == "table" and man.files or {}) do
    local path = base .. rel
    local src = fs.read(path)
    c.mtimes[path] = fs.mtime(path)
    if not src then addErr(rel .. ": listed in the manifest but missing")
    else
      local rec, err = loadChunk(src, rel, M.sandbox())
      if rec ~= nil then local okB, B = pcall(require, "src.colosseum.plus.assets.Buildings"); if okB and type(rec) == "table" and rec.buildings ~= nil then for _, e in ipairs(B.validate(rec, rel)) do addErr(e) end; B.expandRecord(rec); for _, ir in ipairs(B.interiors(rec)) do take(ir, rel .. "#" .. ir.id) end elseif not okB and type(rec) == "table" and rec.buildings ~= nil then addErr(rel .. ": buildings: " .. tostring(B)) end end -- assets2: BUILDINGS -> props / doors / spots + their interior rooms
      if rec == nil then addErr(rel .. ": " .. tostring(err)) else take(rec, rel) end
      c.files[#c.files + 1] = rel
    end
  end
  do local okTf, TF = pcall(require, "src.colosseum.plus.town.TownFit3"); if okTf then local okA, eA = pcall(TF.apply, c); if not okA then c.errors[#c.errors + 1] = "town fit: " .. tostring(eA) end end end -- townfit3: our people / props off the disc towns' ways (town/TownFit3)
  pcall(function() require("src.colosseum.plus.assets.TrueColl").rooms(c.rooms) end) -- cpcoll1: a prop whose typed box closes a way on purpose keeps it
  -- the room editor's saved overlays (development): data only, they replace the repo's for that room
  if opts.devDir then
    for _, name in ipairs(fs.list(opts.devDir) or {}) do
      if name:match("%.lua$") then
        local path = opts.devDir .. "/" .. name
        local src = fs.read(path)
        c.mtimes[path] = fs.mtime(path)
        local rec, err = src and loadChunk(src, "dev/" .. name, {})
        if rec == nil then addErr("dev/" .. name .. ": " .. tostring(err)) else take(rec, "dev/" .. name, true) end
      end
    end
    for id, rec in pairs(c.devRooms) do c.rooms[id] = rec end
    -- round 3: an editor overlay is MERGED over the repo's by entity id (it used to
    -- replace the room's whole list: a file saved before a newer repo NPC existed hid
    -- that NPC - the round-3 "Corwin is missing" case). Repo entities the editor
    -- deleted are named in the file's `removed` list.
    for room, rec in pairs(c.devOverlays) do
      c.repoOverlays[room] = c.overlays[room]
      local o = M.mergeOverlay(c.overlays[room], rec)
      o.files = o.files or {}
      o.files[#o.files + 1] = rec._file
      c.overlays[room] = o
    end
  end
  do local okD, Dr = pcall(require, "src.colosseum.plus.assets.Dress"); if okD then local okA, eA = pcall(Dr.apply, c, fs, base, M); if not okA then c.errors[#c.errors + 1] = "dress: " .. tostring(eA) end end end -- interiors1: DRESS files (data/dress) over + rooms
  pcall(function() require("src.colosseum.plus.assets.MatchIn1").apply(c) end) -- matchin1: a building's inside wears its outside's wall, trim and floor
  do local okI, IS = pcall(require, "src.colosseum.plus.polish.InteriorShapeA"); if okI then for _, r in pairs(c.rooms) do if r._generated and type(r.ground) == "table" and r.ground.x0 then pcall(IS.apply, r, nil, r.ground.x1 - r.ground.x0, r.ground.z1 - r.ground.z0) end end end end -- polishA round 2: the generated interiors get alcoves / a bay / a back room (after their dress: final size and furniture)
  do local okT, T = pcall(require, "src.colosseum.plus.town.TownLink"); if okT then local okA, eA = pcall(T.apply, c); if not okA then c.errors[#c.errors + 1] = "town link: " .. tostring(eA) end end end -- plus12: CINDERSTEP's turn-off on R5 (town/TownLink)
  do local okLv, LvL = pcall(require, "src.colosseum.plus.lava.LavaLink"); if okLv then local okA, eA = pcall(LvL.apply, c); if not okA then c.errors[#c.errors + 1] = "lava link: " .. tostring(eA) end end end -- groudon1: LQ04's way down from the INNER VOLCANO (lava/LavaLink)
  do local okDk, DkL = pcall(require, "src.colosseum.plus.deeplab.DeepLink"); if okDk then local okA, eA = pcall(DkL.apply, c); if not okA then c.errors[#c.errors + 1] = "deep link: " .. tostring(eA) end end end -- registeel1: LQ12's Deep Lab under the Rustgate mine (deeplab/DeepLink)
  do local okSl, SlL = pcall(require, "src.colosseum.plus.spire.SpireLink"); if okSl then local okA, eA = pcall(SlL.apply, c); if not okA then c.errors[#c.errors + 1] = "spire link: " .. tostring(eA) end end end -- rayquaza1: LQ09's HIGHMESA SPIRE (spire/SpireLink)
  pcall(function() require("src.colosseum.plus.polish.ShapeLinkD").apply(c) end) -- polishD: the organic shapes of polish D's former box rooms (polish/ShapeLinkD -> lava/LavaShape)
  do local okOc, OcL = pcall(require, "src.colosseum.plus.ocean.OceanLink"); if okOc then local okA, eA = pcall(OcL.apply, c); if not okA then c.errors[#c.errors + 1] = "ocean link: " .. tostring(eA) end end end -- kyogre1: LQ05's DROP-OFF on the seabed, the Blackwater undertows, the organic rooms' shapes + sculpted rock (plus/ocean)
  do local okDS, DS = pcall(require, "src.colosseum.plus.deepsea.DeepSea"); if okDS then local okA, eA = pcall(DS.apply, c); if not okA then c.errors[#c.errors + 1] = "deep sea: " .. tostring(eA) end end end -- deep1: the deep places' clams, chests, shells, rings (deepsea/DeepSea)
  do local okL, LR = pcall(require, "src.colosseum.plus.legends.LegendRoad"); if okL then local okA, eA = pcall(LR.apply, c); if not okA then c.errors[#c.errors + 1] = "legend road: " .. tostring(eA) end end end -- legends r3: trail markers / chapter gates at the road doors (legends/LegendRoad)
  do local okP2, P2 = pcall(require, "src.colosseum.plus.prologue.P2Road"); if okP2 then local okA, eA = pcall(P2.apply, c); if not okA then c.errors[#c.errors + 1] = "p2 road: " .. tostring(eA) end end end -- plus17: chapter P2 THE LONG ROAD placed on R1 (prologue/P2Road)
  do local okCK, CK = pcall(require, "src.colosseum.plus.postgame.CellKit"); if okCK then local okA, eA = pcall(CK.apply, c); if not okA then c.errors[#c.errors + 1] = "cell kit: " .. tostring(eA) end end end -- postgame1: E2's recovery cells dressed (postgame/CellKit)
  do local okDL, DL = pcall(require, "src.colosseum.plus.desert.DesertLink"); if okDL then local okA, eA = pcall(DL.apply, c); if not okA then c.errors[#c.errors + 1] = "desert link: " .. tostring(eA) end end end -- desert: the deep desert zones joined to their road rooms (desert/DesertLink)
  do local okSU, SU = pcall(require, "src.colosseum.plus.dex.ShadowUnique"); if okSU then local okA, eA = pcall(SU.apply, c); if not okA then c.errors[#c.errors + 1] = "shadow unique: " .. tostring(eA) end end end -- roster1: one Shadow per species across the disc's rows (cache, run time), the + roster, quests and trainers (dex/ShadowUnique)
  do local okS34, S34 = pcall(require, "src.colosseum.plus.hm.StrengthLink34"); if okS34 then local okA, eA = pcall(S34.apply, c); if not okA then c.errors[#c.errors + 1] = "strength link: " .. tostring(eA) end end end -- strength34: the STRENGTH sites (crevices, steps, pockets) joined to their rooms (hm/StrengthLink34)
  do local okRH, RH = pcall(require, "src.colosseum.plus.road.RoadHm1"); if okRH then local okA, eA = pcall(RH.apply, c); if not okA then c.errors[#c.errors + 1] = "roadhm1: " .. tostring(eA) end end end -- roadhm1: the roads' HM sites + hidden areas (road/RoadHm1)
  do local okJ1, J1 = pcall(require, "src.colosseum.plus.jump.JumpSites"); if okJ1 then local okA, eA = pcall(J1.apply, c); if not okA then c.errors[#c.errors + 1] = "jump1: " .. tostring(eA) end end end -- jump1: the road jump sites + the two jump rooms (plus/jump/JumpSites)
  do local okDN, DN = pcall(require, "src.colosseum.plus.daynight.DayNight"); if okDN then local okA, eA = pcall(DN.apply, c); if not okA then c.errors[#c.errors + 1] = "daynight: " .. tostring(eA) end end end -- daynight1: day / night schedules, night people, night shifts, night tables, DN1's shards (plus/daynight)
  do local okEC, EC = pcall(require, "src.colosseum.plus.enemycamp.EnemyCamp"); if okEC then local okA, eA = pcall(EC.apply, c); if not okA then c.errors[#c.errors + 1] = "camp1: " .. tostring(eA) end end end -- camp1: the RUSTFANG RING's enemy camps on the roads - stops, flats, people, the cage / ladder triggers (plus/enemycamp)
  do local okST, ST = pcall(require, "src.colosseum.plus.statue.StatueLink"); if okST then local okA, eA = pcall(ST.apply, c); if not okA then c.errors[#c.errors + 1] = "statues: " .. tostring(eA) end end end -- cpstat1: the statue pedestals + their A plaques in the gyms, the league, the enemy labs (plus/statue)
  do local okQG, QG = pcall(require, "src.colosseum.plus.ux.QuestGivers"); if okQG then local okA, eA = pcall(QG.apply, c); if not okA then c.errors[#c.errors + 1] = "quest givers: " .. tostring(eA) end end end -- cpqflow1: the ANNOUNCE MAILS joined to the quests no person hands out (ux/QuestGivers)
  do local okRM, RM = pcall(require, "src.colosseum.plus.road.RoadMore1"); if okRM then local okA, eA = pcall(RM.apply, c); if not okA then c.errors[#c.errors + 1] = "roadmore: " .. tostring(eA) end end end -- roadkit1: the filled roads (road/RoadMore1, data/roadmore)
  do local okTL, TL = pcall(require, "src.colosseum.plus.polish.TrainerLook1"); if okTL then local okA, eA = pcall(TL.apply, c); if not okA then c.errors[#c.errors + 1] = "trainer look: " .. tostring(eA) end end end -- cptc1: the battle model = the person met in the field (polish/TrainerLook1)
  M.crossCheck(c)
  pcall(function() require("src.colosseum.plus.polish.VillainLeave1").apply(c) end) -- leave1: a quest's villains are gone once it is done
  return c
end

-- round 3: a dev (editor) overlay over the repo's overlay for the same room: entities
-- with the same id are the editor's, the repo's others stay unless `removed` names
-- them, the editor's new ones are added. Each merged entity remembers where it came
-- from (`_src` = "repo" | "dev") for the editor's status list.
function M.mergeOverlay(repo, dev)
  local o = { room = dev.room, files = {}, dev = true, removed = {} }
  for _, f in ipairs(repo and repo.files or {}) do o.files[#o.files + 1] = f end
  local gone = {}
  for _, id in ipairs(type(dev.removed) == "table" and dev.removed or {}) do gone[id] = true; o.removed[#o.removed + 1] = id end
  for _, l in ipairs(M.ENTITY_LISTS) do
    local out, at = {}, {}
    for _, e in ipairs(repo and repo[l] or {}) do
      if not gone[e.id] then
        local c = {}
        for k, v in pairs(e) do c[k] = v end
        c._src = "repo"
        out[#out + 1] = c; at[e.id] = #out
      end
    end
    for _, e in ipairs(dev[l] or {}) do
      local c = {}
      for k, v in pairs(e) do c[k] = v end
      c._src = at[e.id] and "dev (edited)" or "dev"
      if at[e.id] then out[at[e.id]] = c else out[#out + 1] = c; at[e.id] = #out end
    end
    o[l] = out
  end
  return o
end

-- references between records (scripts, text namespaces, chapters' quests)
function M.crossCheck(c)
  local function script(ref, where)
    local ns, name = tostring(ref):match("^([^%.]+)%.(.+)$")
    local q = ns and c.quests[ns]
    if not (q and q.scripts and type(q.scripts[name]) == "function") then
      c.errors[#c.errors + 1] = ("%s: script %s is not defined"):format(where, tostring(ref))
    end
  end
  local function walk(rec, where)
    for _, l in ipairs({ "npcs", "props" }) do -- round 4: "plus:<id>" models must be listed in a models record
      for _, e in ipairs(rec[l] or {}) do
        local mid = type(e.model) == "string" and e.model:match("^plus:(.+)$")
        if mid and not c.models[mid] then c.errors[#c.errors + 1] = ("%s %s %s: + model %s is not in a models record"):format(where, l, e.id, mid) end
        if l == "props" and type(e.piece) == "string" then local okC, def = pcall(require("src.colosseum.plus.assets.Catalog").get, e.piece); if okC and not def then c.errors[#c.errors + 1] = ("%s props %s: piece %s is not in the asset catalog"):format(where, e.id, e.piece) end end -- assets1
      end
    end
    for _, n in ipairs(rec.npcs or {}) do
      if n.talk then script(n.talk, where .. " npc " .. n.id) end
      if n.trainer and not c.trainers[n.trainer] then c.errors[#c.errors + 1] = ("%s npc %s: trainer %s is not defined"):format(where, n.id, n.trainer) end
      if n.trainer and n.talk then c.warnings[#c.warnings + 1] = ("%s npc %s: talk runs, the trainer flow does not"):format(where, n.id) end
    end
    for _, z in ipairs(rec.zones or {}) do
      if not c.encounters[z.table] then c.errors[#c.errors + 1] = ("%s zone %s: encounter table %s is not defined"):format(where, z.id, tostring(z.table)) end
    end
    for _, t in ipairs(rec.triggers or {}) do script(t.script, where .. " trigger " .. t.id) end
    -- round 7: an obstacle's wild table, its gate
    local ids = {}
    for _, o in ipairs(rec.obstacles or {}) do ids[o.id] = o.kind end
    for _, o in ipairs(rec.obstacles or {}) do
      if o.wild and not c.encounters[o.wild] then c.errors[#c.errors + 1] = ("%s obstacle %s: encounter table %s is not defined"):format(where, o.id, o.wild) end
      if o.opens and ids[o.opens] ~= "gate" then c.errors[#c.errors + 1] = ("%s obstacle %s: opens %s, which is not a gate here"):format(where, o.id, o.opens) end
      for _, t in ipairs(o.kind == "lever" and o.turns or {}) do
        if ids[t] ~= "turn" then c.errors[#c.errors + 1] = ("%s lever %s: turns %s, which is not a turntable here"):format(where, o.id, tostring(t)) end
      end
      for _, t in ipairs(o.kind == "lever" and o.toggles or {}) do
        if ids[t] ~= "gate" then c.errors[#c.errors + 1] = ("%s lever %s: toggles %s, which is not a gate here"):format(where, o.id, tostring(t)) end
      end
    end
    for _, d in ipairs(rec.doors or {}) do
      local to = d.to and d.to.room
      if type(to) == "string" and to:sub(1, 5) == "plus:" and not c.rooms[to] then
        c.errors[#c.errors + 1] = ("%s door %s: plus room %s is not defined"):format(where, d.id, to)
      end
    end
  end
  for room, o in pairs(c.overlays) do walk(o, "overlay " .. room) end
  for id, r in pairs(c.rooms) do walk(r, "room " .. id) end
  -- round 7: gyms name their room, HM, leader and trainers
  local hmIds = {}
  for _, h in ipairs(c.hms or {}) do hmIds[h.id] = true end
  for id, g in pairs(c.gyms or {}) do
    if not c.rooms[g.room] then c.errors[#c.errors + 1] = ("gym %s: room %s is not defined"):format(id, tostring(g.room)) end
    if not hmIds[g.hm] then c.errors[#c.errors + 1] = ("gym %s: HM %s is not in an hms record"):format(id, tostring(g.hm)) end
    -- user decision 2026-12-16: the HM is the reward of an NPC main quest, never the leader's
    if g.hmQuest ~= nil and not c.quests[g.hmQuest] then c.errors[#c.errors + 1] = ("gym %s: HM quest %s is not defined"):format(id, tostring(g.hmQuest)) end
    for _, t in ipairs({ g.leader, unpack(g.trainers or {}) }) do
      if not c.trainers[t] then c.errors[#c.errors + 1] = ("gym %s: trainer %s is not defined"):format(id, tostring(t)) end
    end
  end
  for _, ch in ipairs(c.chapters) do
    for _, q in ipairs(ch.quests or {}) do
      if not c.quests[q] then c.errors[#c.errors + 1] = ("chapter %s: quest %s is not defined"):format(ch.id, tostring(q)) end
    end
  end
end

function M.ok(c) return c ~= nil and #c.errors == 0 end

-- a text line ("ns.key" or key + ns), with the player's name filled in
function M.text(c, ns, key, lang)
  local full = key:find("%.") and key or (ns .. "." .. key)
  local tns, tkey = full:match("^([^%.]+)%.(.+)$")
  local l = c.text[lang or "en"] or c.text.en or {}
  local s = l[tns] and l[tns][tkey]
  if s == nil and lang and lang ~= "en" then s = c.text.en and c.text.en[tns] and c.text.en[tns][tkey] end
  -- fix-plus 1: the line's version from before a disc story flag, while that flag is clear (PlusStoryText)
  do
    local tp = c.textPre and (c.textPre[lang or "en"] or c.textPre.en)
    local list = tp and tp[tns] and tp[tns][tkey]
    if list then local alt = require("src.colosseum.plus.PlusStoryText").pick(list); if alt ~= nil then s = alt end end
  end
  if s ~= nil then s = require("src.colosseum.front.PlusMenu10").gameText(s) end -- front r10: the game's POKéMON spelling
  s = require("src.colosseum.PlayerName").fix(s) -- myname1
  return s, full
end

-- ---- hot reload (development) -------------------------------------------------------
local W = {}
W.__index = W
function M.watcher(opts, onReload)
  local self = setmetatable({ opts = opts or {}, onReload = onReload, t = 0, reloads = 0, failures = 0 }, W)
  self.content = M.load(self.opts)
  return self
end

function W:changed()
  local fs = self.opts.fs or M.defaultFs()
  for path, mt in pairs(self.content.mtimes) do
    if fs.mtime(path) ~= mt then return true end
  end
  -- a new editor overlay
  if self.opts.devDir then
    local n = 0
    for _, name in ipairs(fs.list(self.opts.devDir) or {}) do if name:match("%.lua$") then n = n + 1 end end
    local had = 0
    for path in pairs(self.content.mtimes) do if path:sub(1, #self.opts.devDir) == self.opts.devDir then had = had + 1 end end
    if n ~= had then return true end
  end
  return false
end

-- reload now; a set with errors is reported and NOT applied (the last good one stays)
function W:reload()
  local c = M.load(self.opts)
  if M.ok(c) then
    self.content = c
    self.reloads = self.reloads + 1
    self.lastError = nil
    if self.onReload then self.onReload(c) end
    return true
  end
  self.failures = self.failures + 1
  self.lastError = c.errors[1]
  self.content.mtimes = c.mtimes -- do not retry the same broken files every second
  return false, c.errors
end

function W:poll(dt)
  self.t = self.t + (dt or 0)
  if self.t < M.POLL then return false end
  self.t = 0
  if self:changed() then return self:reload() end
  return false
end

return M
