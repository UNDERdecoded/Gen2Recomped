-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ PLUS UX round 2: the OBJECT HINT REGISTRY (user request 2026-12-19: "a icon that appears on the
-- interactable objects from far away so they can tell what they need to do").
--
-- Pure rules (no LOVE): which COLOSSEUM+ object is interactable and which icon it shows. Every current and FUTURE object
-- gets one automatically, from what it already is:
--   * an OBSTACLE (a room's / overlay's `obstacles` list, hm/HmObstacles + puzzle/*): by its `kind` (M.KIND below) - the
--     HM's own symbol for HM obstacles (crack ROCK SMASH, boulder STRENGTH, climb ROCK CLIMB, water SURF, deep / shaft DIVE),
--     the needed TYPE for a TYPE PUZZLE site (puzzle/TypePuzzle: the first type of `need` / the thing's own type), a hand
--     for levers / lifts / mirrors / statues / carts, a gear for consoles / pumps / signal lamps, "?" for signs / plates /
--     lanterns / crystals;
--   * a TRIGGER (a room's `triggers` list - a box that runs a script when Wes walks in): an OBJECT when the last part of
--     its script name (or its id) names one (M.TRIGGER_RULES: lever / valve / crank / winch / pulley / wheel ... -> hand,
--     console / panel / generator / keypad ... -> gear, case / chest / crate / locker ... -> item, first_aid -> heal,
--     board / sign / note / ledger / tablet / stone ... -> "?"); arrivals and walk-through zones (arrive_*, *_in, *_shut,
--     locked, trail, stair ...) never are. An object trigger ALSO answers A (plus/ux/ObjectPrompts) - the walk-in stays;
--   * a FIND (a room's `finds` list, road/RoadFinds): a visible item box -> item; a hidden spot -> nothing (no spoilers).
-- THE OVERRIDE, for special cases, on any obstacle / trigger / find: `uxHint =` (not `hint`: obstacles already use
-- `hint` as a TEXT KEY - the type puzzles' "e2.p1_hint" - and it is never read here)
--     false                     never an icon or a prompt
--     "hand" | "gear" | "item" | "heal" | "clue" | "light"   that icon
--     { icon = "...", hm = "surf"?, type = "FIRE"?, y = n?, near = n?, spent = cond?, prompt = false? }
--         y      the icon's height over the object's feet (room units)
--         near   the radius of Wes's yellow "!" (u beyond the footprint; default M.NEAR)
--         spent  a + condition (PlusField:cond) under which the object has nothing left: no icon, no prompt
--         prompt false: an icon but no "!" / A over Wes (a far landmark)
-- Nothing here reads or writes disc data.

local M = {}
M.NEAR = 30        -- u beyond the footprint: the yellow "!" over Wes (HmObstacles.REACH 15 = A's reach -> 2x)

M.ICONS = { hand = true, gear = true, item = true, heal = true, clue = true, light = true, hm = true, type = true }
M.HM_IDS = { rock_smash = true, strength = true, flash = true, surf = true, rock_climb = true, defog = true, dive = true, fly = true }

-- obstacle kinds -> hint (nil = no icon: floors, gates, turntables, fans, the room-wide dark / fog)
M.KIND = {
  crack = { icon = "hm", hm = "rock_smash", y = 20 },
  boulder = { icon = "hm", hm = "strength", y = 26 },
  climb = { icon = "hm", hm = "rock_climb", y = 30 },
  water = { icon = "hm", hm = "surf", y = 10 },
  deep = { icon = "hm", hm = "dive", y = 10 },
  shaft = { icon = "hm", hm = "dive", y = 18 },
  lever = { icon = "hand", y = 22 },
  lift = { icon = "hand", y = 16 },
  sign = { icon = "clue", y = 22, far = 260 }, -- (175 signs: seen from nearer, never a town full of "?")
  switch = { icon = "clue", y = 10 },
  lantern = { icon = "clue", y = 30 },
  -- puzzle/GymMech14's A-able kinds
  rider = { icon = "hand", y = 20 },
  console = { icon = "gear", y = 22 },
  pump = { icon = "gear", y = 22 },
  beam = { icon = "gear", y = 24 },
  mirror = { icon = "hand", y = 24 },
  statue = { icon = "hand", y = 30 },
  receiver = { icon = "clue", y = 26 },
  -- puzzle/TypePuzzle (the type is filled in per site)
  type = { icon = "type", y = 24 },
}

-- trigger names: area zones first (never objects), then the object words in order (first match wins)
M.TRIGGER_AREA = { "^arrive", "_in%d*$", "^in%d*$", "_out$", "^leave", "_leave$", "locked", "closed", "_shut$", "^shut$",
  "deadend", "^trail", "stair", "^rest$", "^call$", "vista", "viewpoint", "crossed", "_done$", "^ending", "^end_", "^depart",
  "^aboard", "^go_home", "^no_leave", "^raid$", "^chase", "^takeover", "^free$", "^offer$", "^ask$", "^talk_", "^hand_in$",
  "_seen$", "^seen_", "_wait$", "^descend", "^down", "^tube_", "^leap_", "^drift", "^glass_" }
M.TRIGGER_RULES = {
  { "first_aid", "heal" }, { "^aid", "heal" },
  { "console", "gear" }, { "panel", "gear" }, { "control", "gear" }, { "terminal", "gear" }, { "keypad", "gear" },
  { "generator", "gear" }, { "machine", "gear" }, { "reactor", "gear" }, { "transmitter", "gear" }, { "^radio$", "gear" },
  { "relay", "gear" }, { "override", "gear" }, { "interlock", "gear" }, { "computer", "gear" }, { "^pc$", "gear" },
  { "code_lock", "gear" }, { "^dial$", "gear" }, { "^tanks?$", "gear" }, { "^fuel$", "gear" }, { "^pumps$", "gear" },
  { "^purge%d*$", "gear" }, { "^engine", "gear" }, { "^cycle_lock$", "gear" },
  { "lever", "hand" }, { "valve", "hand" }, { "crank", "hand" }, { "winch", "hand" }, { "pulley", "hand" }, { "wheel", "hand" },
  { "brake", "hand" }, { "switch", "hand" }, { "shutter", "hand" }, { "^bolt%d*$", "hand" }, { "^pin%d*$", "hand" },
  { "^plank%d*$", "hand" }, { "^stake%d*$", "hand" }, { "^bell$", "hand" }, { "handcar", "hand" }, { "^net%d*$", "hand" },
  { "rope", "hand" }, { "mirror", "hand" }, { "^lens", "hand" }, { "siphon", "hand" }, { "^drain$", "hand" },
  { "^intake$", "hand" }, { "sluice", "hand" }, { "^plate%d*$", "hand" }, { "^ring%d*$", "hand" }, { "^weight$", "hand" },
  { "^lamp%d*$", "hand" }, { "lantern", "hand" }, { "^pump", "hand" }, { "^well$", "hand" }, { "^well_top$", "hand" },
  { "^hatch$", "hand" }, { "^pipe%d*$", "hand" }, { "^cap$", "hand" }, { "^oldpump$", "hand" }, { "^pan%d+$", "hand" },
  { "^hole%d+$", "hand" }, { "^basin_%a$", "hand" }, { "^vault$", "hand" }, { "^pens$", "hand" },
  { "case", "item" }, { "chest", "item" }, { "crate", "item" }, { "cache", "item" }, { "^box$", "item" }, { "locker", "item" },
  { "satchel", "item" }, { "^sack$", "item" }, { "closet", "item" }, { "^rack$", "item" }, { "^can$", "item" }, { "^oil$", "item" },
  { "berry", "item" }, { "^coin%d*$", "item" }, { "^shell%d*$", "item" }, { "^cup_", "item" }, { "^egg", "item" }, { "^find$", "item" },
  { "board", "clue" }, { "sign", "clue" }, { "^note", "clue" }, { "ledger", "clue" }, { "^page%d*$", "clue" }, { "tablet", "clue" },
  { "stone", "clue" }, { "carving", "clue" }, { "^verse$", "clue" }, { "^records$", "clue" }, { "^chart$", "clue" },
  { "^marks%d*$", "clue" }, { "^clue%d*$", "clue" }, { "^cairn%d*$", "clue" }, { "plaque", "clue" }, { "^photo$", "clue" },
  { "^film$", "clue" }, { "^tag$", "clue" }, { "^brand$", "clue" }, { "tide_mark", "clue" }, { "^tide_glass$", "clue" },
  { "hint", "clue" }, { "^arch_", "clue" }, { "mural", "clue" }, { "inscription", "clue" }, { "^book", "clue" }, { "diary", "clue" },
  { "^spot%d+$", "clue" }, { "^crystal$", "clue" }, { "^seal%d*$", "clue" }, { "^cot$", "clue" }, { "^bunk$", "clue" }, { "^cradle$", "clue" },
}
M.TRIGGER_Y = 24

local function copy(t) local o = {}; for k, v in pairs(t) do o[k] = v end; return o end

-- an author's `uxHint` field -> false (off) | a hint table | nil (none given / a text key)
function M.override(h)
  if h == false then return false end
  if type(h) == "string" then
    if h:find(".", 1, true) then return nil end -- the type puzzles' text key
    if M.ICONS[h] then return { icon = h } end
    if M.HM_IDS[h] then return { icon = "hm", hm = h } end
    return nil
  end
  if type(h) == "table" then
    local o = copy(h)
    if o.hm and not o.icon then o.icon = "hm" end
    if o.type and not o.icon then o.icon = "type" end
    if o.icon == "look" then o.icon = "clue" end -- coordfix looksign: 29 plaques / terminals ask for "look" (no such icon): no hint, and A did nothing
    if not M.ICONS[o.icon or ""] then return nil end
    return o
  end
  return nil
end

-- the type a TYPE PUZZLE site asks for (its first `need`, else the thing's own type) as a name ("FIRE")
function M.typeOf(def)
  local okT, TP = pcall(require, "src.colosseum.plus.puzzle.TypePuzzle")
  if okT and TP and TP.needs then
    local ids = TP.needs(def)
    if ids[1] then return TP.typeName(ids[1]) end
  end
  local n = def and def.need
  if type(n) == "table" then n = n[1] end
  return type(n) == "string" and n:upper() or "NORMAL"
end

-- an obstacle def (kind + fields) -> hint | nil
function M.forObstacle(def)
  if type(def) ~= "table" then return nil end
  local ov = M.override(def.uxHint)
  if ov == false then return nil end
  local base = M.KIND[def.kind or ""]
  if ov then
    local h = base and copy(base) or {}
    for k, v in pairs(ov) do h[k] = v end
    if h.icon == "type" and not h.type then h.type = M.typeOf(def) end
    return h
  end
  if not base then return nil end
  local h = copy(base)
  if def.kind == "type" then
    h.type = M.typeOf(def)
    if h.type == "LIGHT" then h.icon = "light" end
  end
  if def.kind == "statue" and def.fixed then return nil end
  if def.kind == "mirror" and def.fixed then return nil end
  return h
end

-- the words a trigger is known by: the last part of its script name, then its id
function M.triggerWords(t)
  local out = {}
  if type(t.script) == "string" then out[#out + 1] = (t.script:match("([^%.]+)$") or t.script):lower() end
  if type(t.id) == "string" then out[#out + 1] = t.id:lower() end
  return out
end

-- PLUSUX r3: the LAVA / DEEP LAB systems' own positioned parts (plus/lava, plus/deeplab: a room's `lava = { ... }` /
-- `deep = { ... }` lists) - a trigger box with one of them inside it (+ M.SITE_PAD) is that part's handle: the sluice wheels
-- (gates' wx / wz), valves, pumps and bulkheads -> hand; the shutters -> hand; the magnet -> gear; the rigs / captives (a
-- clamped legendary) and the laser curtains -> "?". Look-only keys (cracks, conduits, glows, arcs, coils) are never sites.
M.SITE_LISTS = {
  lava = { gates = "hand", valves = "hand", pumps = "hand", bulkheads = "hand", rigs = "clue", captives = "clue" },
  deep = { shutters = "hand", magnet = "gear", vault = "gear", curtains = "clue" },
}
M.SITE_PAD = 14
local function sitePos(e)
  if type(e) ~= "table" then return nil end
  local x, z = e.wx or e.x, e.wz or e.z
  if type(x) == "number" and type(z) == "number" then return x, z, (not e.wx) and math.min(40, tonumber(e.r) or 0) or 0 end
  return nil
end
-- every site of a room record -> list of { x, z, icon, sys, key, id }
function M.sitesOf(rec)
  local out = {}
  if type(rec) ~= "table" then return out end
  for sys, lists in pairs(M.SITE_LISTS) do
    local d = rec[sys]
    if type(d) == "table" then
      for key, icon in pairs(lists) do
        local l = d[key]
        if type(l) == "table" then
          local x, z, r = sitePos(l)
          if x then out[#out + 1] = { x = x, z = z, r = r, icon = icon, sys = sys, key = key, id = l.id }
          else
            for _, e in ipairs(l) do
              local ex, ez, er = sitePos(e)
              if ex then out[#out + 1] = { x = ex, z = ez, r = er, icon = icon, sys = sys, key = key, id = e.id } end
            end
            for _, e in pairs(l) do -- (a keyed list: magnet = { posts = { ... } })
              if type(e) == "table" and e[1] then for _, q in ipairs(e) do local qx, qz = sitePos(q); if qx then out[#out + 1] = { x = qx, z = qz, icon = icon, sys = sys, key = key, id = q.id } end end end
            end
          end
        end
      end
    end
  end
  return out
end
function M.siteIn(rec, t)
  local w, d = (t.w or 8) + M.SITE_PAD, (t.d or 8) + M.SITE_PAD
  for _, s in ipairs(M.sitesOf(rec)) do
    if math.abs(s.x - t.x) <= w + (s.r or 0) and math.abs(s.z - t.z) <= d + (s.r or 0) then return s end
  end
  return nil
end

-- a trigger -> hint | nil (nil = an area / walk-through zone, not an object). rec = its room / overlay record (for the
-- lava / deep-lab sites), c = the content (for the Light read of its script); both optional
function M.forTrigger(t, rec, c)
  if type(t) ~= "table" or type(t.script) ~= "string" then return nil end
  local ov = M.override(t.uxHint)
  if ov == false then return nil end
  if ov then local h = copy(ov); h.y = h.y or M.TRIGGER_Y; return h end
  local words = M.triggerWords(t)
  local name = words[1]
  for _, p in ipairs(M.TRIGGER_AREA) do if name:find(p) then return nil end end
  for _, w in ipairs(words) do
    for _, r in ipairs(M.TRIGGER_RULES) do
      if w:find(r[1]) then return { icon = r[2], y = M.TRIGGER_Y, word = r[1] } end
    end
    -- (the id is read only when the script's own name says nothing; an area id still wins)
    for _, p in ipairs(M.TRIGGER_AREA) do if w:find(p) then return nil end end
  end
  -- PLUSUX r3: a lava / deep-lab part inside the box
  if type(t.x) == "number" and type(t.z) == "number" then
    local s = M.siteIn(rec, t)
    if s then return { icon = s.icon, y = M.TRIGGER_Y, site = s.sys .. "." .. s.key } end
  end
  -- PLUSUX r3: a script that reads the party's Light tier (p.deepLight / p.light / p.lavaLight ...) = a Light-only site
  if c and M.scriptReadsLight(c, t) then return { icon = "light", y = M.TRIGGER_Y, word = "light" } end
  -- PLUSUX r3: a script that asks YES / NO near its start is a thing to work (a wheel, a clamp rig, a magnet post) -> hand
  if c and M.scriptAsks(c, t) then return { icon = "hand", y = M.TRIGGER_Y, word = "yesno" } end
  return nil
end

-- a find -> hint | nil
function M.forFind(e)
  if type(e) ~= "table" then return nil end
  local ov = M.override(e.uxHint)
  if ov == false then return nil end
  if ov then local h = copy(ov); h.y = h.y or 14; return h end
  if e.hidden then return nil end
  return { icon = "item", y = 14 }
end

-- ---- "would A do anything?" from the script itself ---------------------------------------------------------------------
-- A trigger script that opens with a GUARD and nothing said before it -
--     if p.flag("moss1") then return end                   -> spent once moss1 is set
--     if not p.flag("asked") then return end               -> nothing until asked is set
--     if p.flag("asked") and not p.flag("moss1") then ...  -> only while asked AND not moss1 (the whole body guarded)
-- - does nothing when the guard says so: no icon, no prompt then. Read from the script's own source lines (the data file,
-- by debug.getinfo: the + sandbox keeps line numbers); anything else (a line said first, a helper call) = always useful.
-- -> list of { flag = "ns.name", want = true | false } (all must hold), or {} (no guard known)
M.BASE = "src/colosseum/plus/data/"
M.readFile = nil -- function(path) -> text | nil (tests may set it; default love.filesystem.read, then io.open)
local guardCache = setmetatable({}, { __mode = "k" })
local fileCache = {}
local function readLines(src)
  local path = src and src:match("^[=@](.+)$")
  if not path then return nil end
  if fileCache[path] ~= nil then return fileCache[path] or nil end
  local text
  -- FIX-PLUS r2 (PHENAC's coins kept their icon): nothing sets M.readFile in the game, and io.open with the repo-relative
  -- path finds nothing there (LOVE's own filesystem; a fused build) - no guard was ever read in play. LOVE's reader first.
  local rd = M.readFile or function(p)
    local lf = love and love.filesystem
    if lf and lf.read then local ok, s = pcall(lf.read, p); if ok and type(s) == "string" then return s end end
    local fh = io.open(p, "rb"); if not fh then return nil end; local s = fh:read("*a"); fh:close(); return s
  end
  for _, p in ipairs({ M.BASE .. path, path }) do local ok, s = pcall(rd, p); if ok and type(s) == "string" then text = s; break end end
  local lines = false
  if text then lines = {}; for l in (text .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = l end end
  fileCache[path] = lines
  return lines or nil
end

function M.guardText(text, ns)
  local out = {}
  -- cut at the first call that says / does something (p.<name>( other than p.flag / p.speaker)
  local cut = #text + 1
  for s, name in text:gmatch("()p%.([%a_]+)%(") do if name ~= "flag" and name ~= "speaker" then cut = s; break end end
  local head = text:sub(1, cut - 1)
  local function key(n) return n:find(".", 1, true) and n or ((ns or "?") .. "." .. n) end
  for neg, n in head:gmatch("if%s+(n?o?t?)%s*p%.flag%(%s*\"([^\"]+)\"%s*%)%s+then%s+return%s+end") do
    out[#out + 1] = { flag = key(n), want = (neg == "not") }
  end
  for a, b in head:gmatch("if%s+p%.flag%(%s*\"([^\"]+)\"%s*%)%s+and%s+not%s+p%.flag%(%s*\"([^\"]+)\"%s*%)%s+then") do
    out[#out + 1] = { flag = key(a), want = true }
    out[#out + 1] = { flag = key(b), want = false }
  end
  return out
end

-- FIX-PLUS round 2 (user: PHENAC's coins - SQ14 - kept their item icon after the quest): a ONCE script -
--     coin1 = function(p) if not p.flag("got1") then p.setFlag("got1"); p.say(...) end; <only flags after> end
-- opens on "not yet X? set X and do the thing"; after the block it only sets / reads flags (no line, no item, no
-- battle): spent once X is set. -> { { flag, want = false } } or nil. Strings are blanked before the block is matched.
M.ONCE_AFTER_OK = { flag = true, setFlag = true, setQuest = true, speaker = true }
function M.onceGuard(text, ns)
  local body = text:gsub('"[^"\n]*"', '""')
  local n, rest = body:match('^%s*if%s+not%s+p%.flag%(%s*""%s*%)%s+then%s+p%.setFlag%(%s*""%s*%)()'), nil
  local name, same = text:match('^%s*if%s+not%s+p%.flag%(%s*"([^"]+)"%s*%)%s+then%s+p%.setFlag%(%s*"([^"]+)"')
  if not (n and name and same == name) then return nil end
  local depth, tail = 1, body:sub(n)
  for s, w in tail:gmatch("()([%a_][%w_]*)") do
    if w == "function" or w == "do" or w == "if" then depth = depth + 1
    elseif w == "end" then depth = depth - 1; if depth == 0 then rest = tail:sub(s + 3); break end end
  end
  if not rest then return nil end
  for call in rest:gmatch("p%.([%a_]+)%(") do if not M.ONCE_AFTER_OK[call] then return nil end end
  return { { flag = name:find(".", 1, true) and name or ((ns or "?") .. "." .. name), want = false } }
end

function M.guardsOf(fn, ns)
  if type(fn) ~= "function" then return {} end
  local g = guardCache[fn]
  if g then return g end
  g = {}
  local okI, info = pcall(debug.getinfo, fn, "S")
  if okI and info and info.linedefined and info.linedefined > 0 then
    local lines = readLines(info.source)
    if lines then
      local parts = {}
      for i = info.linedefined, math.min(#lines, info.linedefined + 4, info.lastlinedefined or 1e9) do parts[#parts + 1] = lines[i] end
      local text = table.concat(parts, "\n")
      text = text:gsub("^.-function%s*%b()", "", 1)
      g = M.guardText(text, ns)
      if #g == 0 and not M.ONCE_OFF then -- FIX-PLUS r2: the ONCE script (its whole body: the block's end can be lines down)
        local all = {}
        for i = info.linedefined, math.min(#lines, info.lastlinedefined or info.linedefined, info.linedefined + 60) do all[#all + 1] = lines[i] end
        local whole = table.concat(all, "\n"):gsub("^.-function%s*%b()", "", 1)
        whole = whole:gsub("%s*end%s*,?%s*$", "") -- (the function's own end)
        g = M.onceGuard(whole, ns) or g
      end
    end
  end
  guardCache[fn] = g
  return g
end

-- PLUSUX r3: the script's first lines as text ("" when unknown)
local textCache = setmetatable({}, { __mode = "k" })
function M.scriptText(fn, n)
  if type(fn) ~= "function" then return "" end
  if textCache[fn] then return textCache[fn] end
  local text = ""
  local okI, info = pcall(debug.getinfo, fn, "S")
  if okI and info and info.linedefined and info.linedefined > 0 then
    local lines = readLines(info.source)
    if lines then
      local parts = {}
      for i = info.linedefined, math.min(#lines, info.linedefined + (n or 12), info.lastlinedefined or 1e9) do parts[#parts + 1] = lines[i] end
      text = table.concat(parts, "\n")
    end
  end
  textCache[fn] = text
  return text
end
local function scriptFn(c, t)
  local ns, name = tostring(t.script):match("^([^%.]+)%.(.+)$")
  local q = ns and c and c.quests and c.quests[ns]
  return q and q.scripts and q.scripts[name]
end
function M.scriptAsks(c, t)
  return M.scriptText(scriptFn(c, t)):find("p%.yesno%(") ~= nil
end
function M.scriptReadsLight(c, t)
  local txt = M.scriptText(scriptFn(c, t))
  return txt:find("p%.deepLight%(") ~= nil or txt:find("p%.lavaLight%(") ~= nil or txt:find("p%.light%(%)") ~= nil
end

-- the guards of a trigger's script in content c
function M.triggerGuards(c, t)
  local ns, name = tostring(t.script):match("^([^%.]+)%.(.+)$")
  local q = ns and c and c.quests and c.quests[ns]
  local fn = q and q.scripts and q.scripts[name]
  return M.guardsOf(fn, ns)
end

-- the atlas cell an icon draws from: "hand" | "hm_surf" | "type_FIRE" | ...
function M.cellOf(h)
  if not h then return nil end
  if h.icon == "hm" then return "hm_" .. tostring(h.hm) end
  if h.icon == "type" then return "type_" .. tostring(h.type or "NORMAL") end
  return h.icon
end

-- a whole content table -> every interactable object with its hint (the coverage test and the harness)
-- -> list of { where, src = "obstacle" | "trigger" | "find", id, hint }, and the triggers left as areas
function M.scan(c)
  local objs, areas = {}, {}
  local function walk(rec, where)
    for _, o in ipairs(rec.obstacles or {}) do
      local h = M.forObstacle(o)
      objs[#objs + 1] = { where = where, src = "obstacle", id = o.id, kind = o.kind, hint = h, def = o }
    end
    for _, t in ipairs(rec.triggers or {}) do
      local h = M.forTrigger(t, rec, c)
      if h then objs[#objs + 1] = { where = where, src = "trigger", id = t.id, kind = "trigger", hint = h, def = t }
      else areas[#areas + 1] = { where = where, id = t.id, script = t.script, def = t } end
    end
    for _, e in ipairs(rec.finds or {}) do
      local h = M.forFind(e)
      objs[#objs + 1] = { where = where, src = "find", id = e.id, kind = e.hidden and "hidden" or "find", hint = h, def = e }
    end
  end
  local ids = {}
  for id in pairs(c.rooms or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do walk(c.rooms[id], id) end
  local ov = {}
  for id in pairs(c.overlays or {}) do ov[#ov + 1] = id end
  table.sort(ov)
  for _, id in ipairs(ov) do walk(c.overlays[id], "overlay " .. id) end
  return objs, areas
end

return M
