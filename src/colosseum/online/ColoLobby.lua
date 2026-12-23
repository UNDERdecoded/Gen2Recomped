-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LINK LOBBY: PYRITE COLOSSEUM'S COUNTER (online round 4).
--
-- While the player is in a world AND came to the hall by LINK > GO TO THE
-- LOBBY (a lobby trip, ColoLobbyTrip; onlinebusy1), the receptionist at
-- Pyrite Colosseum's counter (room M2_enter_1F) takes link entries instead of
-- the story's registration: A on her opens the counter window (ColoLobbyScreens) -- her
-- own welcome line from the room's text, then TRADE / SINGLE BATTLE /
-- DOUBLE BATTLE / CANCEL in the disc's own words (the trade menu's and the
-- Battle Mode menu's text, ColoImport4), a player in the same room, and for
-- a battle the host's COLOSSEUM (stage) and the level rule (Max. Lv 50 /
-- Max. Lv 100). Out of a world she is the story's as always.
--
-- The receptionist is found from the room's own script: the NPC whose talk
-- function shows one of the counter's welcome lines (ScriptCode.calls, the
-- message native 54) -- no position or model guess.
--
-- Stages: every battle-field row whose stage archive is a "_colo" one, named
-- by the Battle Mode's colosseum names. Which archive is which colosseum is
-- RECONSTRUCTED from the archive's area prefix (M1 Phenac, M2 Pyrite, M4 The
-- Under, D4 Realgam Tower, T1 the Battle Mode-only Orre Colosseum, D2 Mt.
-- Battle: no colosseum line of its own, so its name is ours): the
-- Battle Mode's colosseum -> field table was not located in start.dol.
-- Round 7: WHICH ROWS are Battle Mode's comes from the disc: the battle-field
-- table's own row names (common text) mark the Battle Mode copies of the
-- colosseums with the "tool" prefix (the Battle Mode menu is the disc's
-- `system_tool`) - six rows, one per colosseum incl. the Battle Mode-only
-- one; the story's own copies (and The Under's lower colosseum, which has
-- no Battle Mode copy) are no longer offered. Still RECONSTRUCTED: the
-- English name per archive (above). start.dol's Colosseum CHALLENGE list
-- (0x80268070: 6 x { picture id, name id }, menu code 0x8006FEE4, rules
-- 0x80268940: 0x54-byte rule records) holds names and rules, no field ids.
-- No game data in this file (message ids are format constants).

local Lobby = {}

Lobby.ROOM = "M2_enter_1F"
Lobby.WELCOME = { [20370] = true, [23456] = true } -- the counter's welcome lines (message ids)
Lobby.GREETING = 20370
-- the Battle Mode menu's (system_tool) and the trade menu's (p_exchange) lines
Lobby.TEXT = {
  trade = { 17378, "p_exchange", "TRADE" },
  cancel = { 17379, "p_exchange", "CANCEL" },
  single = { 15655, "system_tool", "SINGLE BATTLE" },
  double = { 15656, "system_tool", "DOUBLE BATTLE" },
  singleDesc = { 15405, "system_tool", "One POKeMON each at a time." },
  doubleDesc = { 15407, "system_tool", "Two POKeMON each at a time." },
  whichColo = { 15337, "system_tool", "Which COLOSSEUM do you want to battle in?" },
  rules = { 15384, "system_tool", "Choose the rules." },
  lv50 = { 15741, "system_tool", "Max. Lv 50" },
  lv100 = { 15742, "system_tool", "Max. Lv 100" },
  shadowBattle = { 17447, "system_tool", "SHADOW POKeMON cannot be entered!" },
  levelRule = { 17454, "system_tool", "There is at least one POKeMON that does not meet the level rule!" },
  shadowTrade = { 17375, "p_exchange", "A SHADOW POKeMON can't be traded." },
  pickTrade = { 17369, "p_exchange", "Select the POKeMON to be traded." },
}
-- the colosseum names by the stage archive's area prefix (RECONSTRUCTED mapping, see the header)
Lobby.STAGE_NAMES = {
  M1 = { 15339, "PHENAC STADIUM" }, M2 = { 15779, "PYRITE COLOSSEUM" }, M4 = { 15781, "THE UNDER COLOSSEUM" },
  T1 = { 15783, "ORRE COLOSSEUM" }, D4 = { 15784, "TOWER COLOSSEUM" }, D2 = { nil, "MT. BATTLE" },
}
-- round 5: two stages the Battle Mode's names don't tell apart / don't name: the
-- disc's own PLACE names (the common text's location list) by archive -- The
-- Under's lower colosseum and Mt. Battle's (message ids, format constants)
Lobby.PLACE_NAMES = { M4_bottom_colo = { 3520, "DEEP COLOSSEUM" }, D2_crater_colo_bf = { 3516, "MT.BTL COLOSSEUM" } }
Lobby.LEVELS = { 50, 100 }

-- a disc line by key (co:discLine reads the cache's text file), the first
-- line only when `first`; the English fallback when the cache lacks it
function Lobby.line(co, key, first)
  local t = Lobby.TEXT[key]
  if not t then return tostring(key) end
  local s = co and co.discLineRaw and co:discLineRaw(t[1], t[2])
  if s then return Lobby.clean(s, first) end
  return t[3]
end

-- a raw message -> plain text ("\1\0" a line break kept as a space, or cut there with `first`)
function Lobby.clean(s, first)
  if type(s) ~= "string" then return nil end
  if first then s = s:match("^(.-)\1[%z\2\3]") or s end
  s = s:gsub("\1[%z\2\3]", " "):gsub("\1.", ""):gsub("[%z\2-\31]", ""):gsub("  +", " ")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

-- ---- the receptionist -------------------------------------------------------------

-- does the talk function sid show a welcome line? (vm = the room's ScriptVM: vm.s, vm.h)
function Lobby.talksWelcome(vm, sid)
  if not (vm and vm.s and vm.h and type(sid) == "number") then return false end
  if math.floor(sid / 65536) ~= 0x0100 then return false end
  local S = require("src.colosseum.ScriptCode")
  local ok, calls = pcall(S.calls, vm.s, vm.h, sid % 65536)
  if not ok then return false end
  for _, c in ipairs(calls or {}) do
    if c.native == S.NATIVE_MESSAGE and Lobby.WELCOME[c.args[3]] then return true end
  end
  return false
end

-- the receptionist NPC in the field's room, or nil (memoised per room load)
function Lobby.receptionist(f)
  if not (f and f.rec and f.rec.archive == Lobby.ROOM) then return nil end
  local vm = f.scripts and f.scripts.vm
  if f._coloLobbyVm ~= vm then
    f._coloLobbyVm, f._coloLobbyNpc = vm, false
    for _, n in ipairs(f.npcs or {}) do
      if n.source and Lobby.talksWelcome(vm, n.source.s) then f._coloLobbyNpc = n break end
    end
  end
  local n = f._coloLobbyNpc
  if n then
    -- still placed (the room keeps its NPC list)
    for _, m in ipairs(f.npcs or {}) do if m == n then return n end end
  end
  return nil
end

-- A pressed in the field while in a world: the counter? (co = ColoOnline)
-- onlinebusy1 (user: "Pyrite Colosseum's counter doesn't play the STORY parts while online"): the
-- link counter answers ONLY on a lobby trip (LINK > GO TO THE LOBBY, ColoLobbyTrip); everywhere else -
-- online or not - the receptionist is the story's (her challenge, battles and scenes from the disc).
Lobby.stats = Lobby.stats or { story = 0, counter = 0 }
function Lobby.tryTalk(co, f)
  local okT, onTrip = pcall(function() return require("src.colosseum.online.ColoLobbyTrip").inLobby(f) end)
  if not (okT and onTrip) then
    if Lobby.receptionist(f) then Lobby.stats.story = Lobby.stats.story + 1 end
    return false
  end
  Lobby.stats.counter = Lobby.stats.counter + 1
  local npc = Lobby.receptionist(f)
  if not npc then return false end
  local front = f.events and f.events.facingNpc and f.events:facingNpc()
  if front ~= npc then return false end
  -- she turns to Wes, as the story's talk does
  local p = f.player
  npc.homeFacing = npc.homeFacing or npc.facing
  npc.facing = math.deg(math.atan2(p.x - npc.x, p.z - npc.z))
  co:push(require("src.ui.online.colosseum.ColoLobbyScreens").counter(npc))
  return true
end

-- ---- partners, stages ------------------------------------------------------------

-- the world's other players in this room: { { pid, name } } (members = WorldClient members)
function Lobby.partners(members, you, room)
  local out = {}
  for pid, m in pairs(members or {}) do
    if pid ~= you and type(m) == "table" and m.pos and m.pos.m == room then
      out[#out + 1] = { pid = pid, name = tostring(m.name or "?") }
    end
  end
  table.sort(out, function(a, b) return tostring(a.name) < tostring(b.name) end)
  return out
end

-- the stages: { { id = field row, archive, name } }, one per "_colo" archive (its lowest row)
-- the "tool" prefix of a battle-field row's own name (UTF-8 katakana: a label, not game text)
Lobby.TOOL_PREFIX = "YZY88Yy"

-- round 7: is this field row one of Battle Mode's (its own name says "tool")?
function Lobby.isToolRow(row, nameOf)
  if not (nameOf and type(row) == "table" and type(row.name) == "number" and row.name > 0) then return false end
  local okN, nm = pcall(nameOf, row.name, "common")
  return okN and type(nm) == "string" and nm:sub(1, #Lobby.TOOL_PREFIX) == Lobby.TOOL_PREFIX
end

function Lobby.stages(fields, nameOf)
  local best = {}
  local tool = {}
  for id, row in pairs(fields or {}) do
    local a = type(row) == "table" and row.archive
    if type(id) == "number" and type(a) == "string" and a:find("_colo", 1, true) then
      if not best[a] or id < best[a] then best[a] = id end
      if Lobby.isToolRow(row, nameOf) and (not tool[a] or id < tool[a]) then tool[a] = id end
    end
  end
  -- round 7: Battle Mode's own rows when the disc's names mark them
  if next(tool) then best = tool end
  local list = {}
  for a, id in pairs(best) do list[#list + 1] = { id = id, archive = a } end
  table.sort(list, function(x, y) return x.id < y.id end)
  local count = {}
  for _, s in ipairs(list) do
    local pre = s.archive:match("^(%u%d)_")
    local nm = pre and Lobby.STAGE_NAMES[pre]
    local place = Lobby.PLACE_NAMES[s.archive]
    local name
    if place then name = (nameOf and nameOf(place[1], "common")) or place[2] end -- round 5
    name = name or (nm and ((nm[1] and nameOf and nameOf(nm[1])) or nm[2])) or Lobby.tidy(s.archive)
    count[name] = (count[name] or 0) + 1
    s.name = count[name] > 1 and (name .. " " .. count[name]) or name
  end
  return list
end

-- an archive name never shown raw: "D2_crater_colo_bf" -> "CRATER COLOSSEUM"
function Lobby.tidy(archive)
  local s = tostring(archive or ""):gsub("^%u%d_", ""):gsub("_bf$", ""):gsub("colo$", "colosseum")
  return (s:gsub("_", " "):upper())
end

-- ---- the level rule (pure) --------------------------------------------------------

-- which members a level rule keeps: Max. Lv lv; nil / >= 100 keeps all
function Lobby.levelOk(member, lv)
  if not lv or lv >= 100 then return true end
  return type(member) == "table" and (member.level or member.lv or 0) <= lv
end

function Lobby.validLevel(lv) return lv == 50 or lv == 100 end

-- round 5: how many POKeMON that would enter break the rule (SHADOW POKeMON
-- and non-POKeMON never enter, so they don't count)
function Lobby.overRule(party, lv)
  local n = 0
  for _, m in ipairs(party or {}) do
    local shadow = type(m) == "table" and type(m.shadow) == "number" and m.shadow ~= 0
    if type(m) == "table" and m.species and not shadow and not Lobby.levelOk(m, lv) then n = n + 1 end
  end
  return n
end

return Lobby
