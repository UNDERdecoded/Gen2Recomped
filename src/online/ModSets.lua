-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MOD SETS ONLINE (onlmods1, USER 2026-12-26: "we also want the official
-- servers to work with mods").
--
-- Every enabled mod gets an ONLINE CLASS:
--
--   cosmetic   voxels, shaders, HUD, sound, translations: never blocks
--              anything and never rides the comparison (two players with
--              different looks meet, trade and battle as if vanilla)
--   gameplay   anything that changes what is shared: species / moves /
--              items / rules, Colosseum+ content, stat editors.  Declared in
--              the hello's `modset` (id + version + a content hash), and two
--              players BATTLE only with the same gameplay set; they still
--              meet in a world, see each other, chat and invite, and TRADE
--              with every POKeMON checked by the receiving game (an unknown
--              species / move / item is refused, never written to a save)
--   offline    the mod's author says it can't go online at all (manifest
--              "online": "offline-only"): online play asks to switch it off
--
-- The class comes from the manifest's "online" field; without one: a
-- translation or a run-rules mod (Nuzlocke: hello.runModes covers it) is
-- cosmetic, affects_link / an overhaul is gameplay, a GRAPHICS / AUDIO / UI
-- category is cosmetic, anything else is gameplay (the safe default: it only
-- narrows who you battle).  A COSMETIC claim is checked: a mod that wrote a
-- record into a gameplay registry (the link surface, items, learnsets,
-- evolutions) is gameplay whatever its manifest says.
--
-- PROTOCOL: the hello gains `modset = { v = 1, key, list = { { id, version,
-- hash } } }` (additive: older builds ignore it).  A hello without it is an
-- older build: its `mods` array is read the way that build read it (every
-- non-translation mod counts), and so is ours for that comparison, so an old
-- client and a new one agree.  The key is always recomputed from the list,
-- never trusted from the wire.  Pure: no I/O; hub-safe.

local ModSets = {}

ModSets.VERSION = 1
ModSets.MAX_LIST = 32
ModSets.MAX_ID = 48

ModSets.CLASSES = { cosmetic = true, gameplay = true, offline = true }

-- manifest "online" spellings -> class
local NORMAL = {
  cosmetic = "cosmetic", visual = "cosmetic", client = "cosmetic",
  gameplay = "gameplay", shared = "gameplay",
  ["offline-only"] = "offline", offline = "offline", offline_only = "offline",
}
ModSets.NORMAL = NORMAL

-- categories that are cosmetic by default (mods/*/manifest.json "category")
ModSets.COSMETIC_CATEGORIES = {
  GRAPHICS = true, AUDIO = true, MUSIC = true, SOUND = true, UI = true, HUD = true,
  VISUAL = true, VISUALS = true, THEME = true, SHADERS = true, LANGUAGE = true,
}

-- registries a cosmetic mod may not write: what a lockstep turn or a
-- rebuilt / evolving traded mon reads (Handshake.LINK_SURFACE + trade data)
ModSets.GAMEPLAY_REGISTRIES = {
  pokemon = true, moves = true, type_chart = true, statuses = true,
  move_effects = true, balls = true, rulesets = true, constants = true,
  link_fields = true, items = true, learnsets = true, evolutions = true,
  abilities = true, natures = true,
}

function ModSets.normalize(v)
  if type(v) ~= "string" then return nil end
  return NORMAL[v:lower()]
end

-- the class a manifest asks for (before the check), and why
function ModSets.declared(manifest)
  if type(manifest) ~= "table" then return "gameplay", "default" end
  local c = ModSets.normalize(manifest.online)
  if c then return c, "manifest" end
  if manifest.language == true then return "cosmetic", "language" end
  if manifest.run_rules == true and manifest.affects_link ~= true then return "cosmetic", "rules" end
  if manifest.affects_link == true then return "gameplay", "affects_link" end
  if ModSets.COSMETIC_CATEGORIES[tostring(manifest.category or ""):upper()] then
    return "cosmetic", "category"
  end
  return "gameplay", "default"
end

-- did mod `id` write anything into a gameplay registry? (loader = game.mods)
function ModSets.ownsGameplay(loader, id)
  if type(loader) ~= "table" or id == nil then return false end
  for name, registry in pairs(loader.content or {}) do
    if ModSets.GAMEPLAY_REGISTRIES[name] and type(registry) == "table" then
      for _, list in pairs(registry.ops or {}) do
        for _, entry in ipairs(list) do
          if type(entry) == "table" and entry.owner == id then return true end
        end
      end
    end
  end
  return false
end

-- class, verified, why.  `verified` is false when a cosmetic claim failed
-- the check (the mod is then gameplay).
function ModSets.classOf(manifest, loader)
  local c, why = ModSets.declared(manifest)
  if c == "cosmetic" and type(manifest) == "table" then
    if manifest.affects_link == true and manifest.language ~= true then
      return "gameplay", false, "affects_link"
    end
    if ModSets.ownsGameplay(loader, manifest.id) then
      return "gameplay", false, "writes_gameplay"
    end
  end
  return c, true, why
end

-- ------------------------------------------------------------ content hash

local function digest(text)
  local ok, F = pcall(require, "src.link.Fingerprint")
  if ok and type(F) == "table" and F.digest then return F.digest(text) end
  -- fallback (tools without the link modules): a plain 32-bit FNV-ish sum
  local h = 2166136261
  for i = 1, #text do h = (h * 31 + text:byte(i)) % 4294967296 end
  return ("%08x"):format(h)
end
ModSets.digest = digest

-- deterministic, depth-limited text of a value (sorted keys)
local function ser(v, depth, out)
  local t = type(v)
  if t == "table" then
    if depth > 4 then out[#out + 1] = "{..}" return end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    out[#out + 1] = "{"
    for _, k in ipairs(keys) do
      out[#out + 1] = tostring(k) .. "="
      ser(v[k], depth + 1, out)
      out[#out + 1] = ";"
    end
    out[#out + 1] = "}"
  elseif t == "string" or t == "number" or t == "boolean" then
    out[#out + 1] = tostring(v)
  else
    out[#out + 1] = t
  end
end

-- the gameplay mod's content hash: its manifest identity + every record it
-- wrote into a gameplay registry (so two installs of "1.0.0" that differ
-- in data disagree)
function ModSets.hashOf(manifest, loader)
  local out = { tostring(manifest.id), "|", tostring(manifest.version), "|",
                tostring(manifest.profile), "|", tostring(manifest.category), "|",
                tostring(manifest.online) }
  if type(loader) == "table" then
    local names = {}
    for name in pairs(loader.content or {}) do
      if ModSets.GAMEPLAY_REGISTRIES[name] then names[#names + 1] = name end
    end
    table.sort(names)
    for _, name in ipairs(names) do
      local ops = (loader.content[name] or {}).ops or {}
      local ids = {}
      for rid in pairs(ops) do ids[#ids + 1] = rid end
      table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
      for _, rid in ipairs(ids) do
        for _, entry in ipairs(ops[rid]) do
          if type(entry) == "table" and entry.owner == manifest.id then
            out[#out + 1] = "[" .. name .. ":" .. tostring(rid) .. ":" .. tostring(entry.op) .. "]"
            ser(entry.value, 0, out)
          end
        end
      end
    end
  end
  return digest(table.concat(out))
end

-- ------------------------------------------------------------ the set

-- game modes that are gameplay content without being a mods/ folder
-- (Colosseum+): function(game) -> { id, version, hash } or nil
ModSets.providers = {}
function ModSets.addProvider(name, fn)
  ModSets.providers[name] = fn
end

local function cleanStr(v, max)
  if type(v) ~= "string" and type(v) ~= "number" then return nil end
  v = tostring(v):gsub("[%z\1-\31,@#]", "")
  if v == "" then return nil end
  return v:sub(1, max or ModSets.MAX_ID)
end

function ModSets.key(list)
  local parts = {}
  for _, e in ipairs(list or {}) do
    parts[#parts + 1] = ("%s@%s#%s"):format(e.id, tostring(e.version or "?"), tostring(e.hash or "-"))
  end
  table.sort(parts)
  return table.concat(parts, ",")
end

local function sortById(list)
  table.sort(list, function(a, b) return tostring(a.id) < tostring(b.id) end)
  return list
end

-- this install's modset: gameplay list (+ provider entries), cosmetic ids,
-- offline-only ids (these block online play; they never ride the wire)
function ModSets.build(game)
  local list, cosmetic, offline = {}, {}, {}
  local loader = type(game) == "table" and game.mods or nil
  if type(loader) == "table" and loader.status then
    local ok, status = pcall(loader.status, loader)
    for _, manifest in ipairs((ok and status and status.loaded) or {}) do
      local c = ModSets.classOf(manifest, loader)
      if c == "cosmetic" then
        cosmetic[#cosmetic + 1] = tostring(manifest.id)
      elseif c == "offline" then
        offline[#offline + 1] = { id = manifest.id, version = manifest.version }
      else
        list[#list + 1] = { id = cleanStr(manifest.id) or "?", version = cleanStr(manifest.version, 24) or "?",
                            hash = ModSets.hashOf(manifest, loader) }
      end
    end
  end
  local names = {}
  for name in pairs(ModSets.providers) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    local ok, e = pcall(ModSets.providers[name], game)
    if ok and type(e) == "table" and e.id then
      list[#list + 1] = { id = cleanStr(e.id) or name, version = cleanStr(e.version, 24) or "?",
                          hash = cleanStr(e.hash, 24) or "-" }
    end
  end
  sortById(list)
  table.sort(cosmetic)
  return { v = ModSets.VERSION, key = ModSets.key(list), list = list,
           cosmetic = #cosmetic, cosmeticIds = cosmetic, offline = offline }
end

-- the wire form (no offline list, no cosmetic ids: only a count)
function ModSets.wire(set)
  set = set or {}
  local list = {}
  for i, e in ipairs(set.list or {}) do
    if i > ModSets.MAX_LIST then break end
    list[i] = { id = e.id, version = e.version, hash = e.hash }
  end
  return { v = ModSets.VERSION, key = ModSets.key(list), list = list, cosmetic = tonumber(set.cosmetic) or 0 }
end

-- an older build's reading of a mods array: every mod except a translation
-- / a run-rules mod that claims no link effect
local function legacyList(mods)
  local list = {}
  for i, m in ipairs(type(mods) == "table" and mods or {}) do
    if i > 64 then break end
    if type(m) == "table" then
      local skip = (m.language == true and not m.affectsLink) or (m.runRules == true and not m.affectsLink)
      if not skip then
        list[#list + 1] = { id = cleanStr(m.id) or "?", version = cleanStr(m.version, 24) or "?", hash = "-" }
      end
    end
  end
  return sortById(list)
end

-- a hello's modset, sanitized and with its key recomputed; legacy = an
-- older build (no modset): read from its mods array
function ModSets.fromHello(h)
  if type(h) ~= "table" then return { v = 0, key = "", list = {}, legacy = true } end
  local m = h.modset
  if type(m) == "table" and tonumber(m.v) and type(m.list) == "table" then
    local list = {}
    for i, e in ipairs(m.list) do
      if i > ModSets.MAX_LIST then break end
      if type(e) == "table" and cleanStr(e.id) then
        list[#list + 1] = { id = cleanStr(e.id), version = cleanStr(e.version, 24) or "?",
                            hash = cleanStr(e.hash, 24) or "-" }
      end
    end
    sortById(list)
    return { v = tonumber(m.v), key = ModSets.key(list), list = list,
             cosmetic = math.max(0, math.floor(tonumber(m.cosmetic) or 0)) }
  end
  local list = legacyList(h.mods)
  return { v = 0, key = ModSets.key(list), list = list, legacy = true }
end

-- the two hellos' sets in a comparable form: both new -> their modsets; if
-- either is an older build, both are read the old way from `mods`
function ModSets.pairSets(a, b)
  local sa, sb = ModSets.fromHello(a), ModSets.fromHello(b)
  if sa.legacy or sb.legacy then
    local la = legacyList(type(a) == "table" and a.mods)
    local lb = legacyList(type(b) == "table" and b.mods)
    return { key = ModSets.key(la), list = la, legacy = true },
           { key = ModSets.key(lb), list = lb, legacy = true }
  end
  return sa, sb
end

function ModSets.diff(mine, theirs)
  local function index(set)
    local t = {}
    for _, e in ipairs((set and set.list) or {}) do t[e.id] = e end
    return t
  end
  local a, b = index(mine), index(theirs)
  local onlyMine, onlyTheirs, differing = {}, {}, {}
  for id, e in pairs(a) do
    local o = b[id]
    if not o then onlyMine[#onlyMine + 1] = e
    elseif tostring(o.version) ~= tostring(e.version) or tostring(o.hash) ~= tostring(e.hash) then
      differing[#differing + 1] = { id = id, mine = e.version, theirs = o.version,
                                    sameVersion = tostring(o.version) == tostring(e.version) }
    end
  end
  for id, e in pairs(b) do if not a[id] then onlyTheirs[#onlyTheirs + 1] = e end end
  sortById(onlyMine) sortById(onlyTheirs) sortById(differing)
  return { onlyMine = onlyMine, onlyTheirs = onlyTheirs, differing = differing }
end

-- same gameplay set?  -> bool, diff
function ModSets.compatible(helloA, helloB)
  local a, b = ModSets.pairSets(helloA, helloB)
  if a.key == b.key then return true, nil end
  return false, ModSets.diff(a, b)
end

-- onlmods2 (USER 2026-12-26: "colloseum and colloseum+ should be able to play
-- online together in maps they share"): set entries that a BATTLE can leave
-- behind -- against a player who lacks the entry, its side plays by the base
-- game's rules (COLOSSEUM+: no Light layer, no + moves, the disc's battle
-- rules; ColoLink checks the party and says what has to stay home).  Two
-- players who BOTH have the entry still need the same version / hash.
ModSets.CLASSIC = { colosseum_plus = true }

-- the set's key without its CLASSIC entries (the battle tag the host puts in
-- presence as `mk`: COLOSSEUM+ and the original game show the same one)
function ModSets.battleKey(set)
  local list = {}
  for _, e in ipairs((set and set.list) or {}) do
    if not ModSets.CLASSIC[e.id] then list[#list + 1] = e end
  end
  return ModSets.key(list)
end

-- may these two players BATTLE? -> bool, classic (true: only CLASSIC entries
-- differ, the battle runs under the base game's rules), diff
function ModSets.battleCompatible(helloA, helloB)
  local a, b = ModSets.pairSets(helloA, helloB)
  if a.key == b.key then return true, false, nil end
  local diff = ModSets.diff(a, b)
  if #diff.differing > 0 then return false, false, diff end
  for _, e in ipairs(diff.onlyMine) do if not ModSets.CLASSIC[e.id] then return false, false, diff end end
  for _, e in ipairs(diff.onlyTheirs) do if not ModSets.CLASSIC[e.id] then return false, false, diff end end
  return true, true, diff
end

-- what two players may do together: { join, trade, battle, classic, reason }
function ModSets.policy(helloA, helloB)
  local same, diff = ModSets.compatible(helloA, helloB)
  local battle, classic = ModSets.battleCompatible(helloA, helloB) -- onlmods2
  return { join = true, trade = true, battle = battle, classic = classic or nil, same = same, diff = diff,
           reason = (not battle) and "mod_mismatch" or nil }
end

-- a short public tag of a gameplay key for presence (nil: no gameplay mods)
function ModSets.shortKey(key)
  if type(key) ~= "string" or key == "" then return nil end
  return digest(key):sub(1, 8)
end

-- ------------------------------------------------------------ this install

-- the enabled offline-only mods (block online play)
function ModSets.blockers(game)
  return ModSets.build(game).offline
end

function ModSets.onlineAllowed(game)
  return #ModSets.blockers(game) == 0
end

-- ------------------------------------------------------------ text

local WIDTH = 19

local function wrap(lines, text)
  while #text > WIDTH do
    local cut = text:sub(1, WIDTH + 1):match("^.*()%s")
    if not cut or cut <= 1 then cut = WIDTH + 1 end
    lines[#lines + 1] = text:sub(1, cut - 1)
    text = text:sub(cut + 1)
  end
  if #text > 0 then lines[#lines + 1] = text end
end
ModSets.wrap = wrap

-- short screen names for set entries that are not mods/ folders
ModSets.DISPLAY = { colosseum_plus = "HEART OF ORRE" } -- cprename1: COLOSSEUM: HEART OF ORRE (the id stays colosseum_plus)
local function name(id)
  if ModSets.DISPLAY[id] then return ModSets.DISPLAY[id] end
  return (tostring(id):upper():gsub("_", " "):sub(1, 12))
end

-- the notice lines for two different gameplay sets
function ModSets.describe(diff, mode, peerName)
  local lines = {}
  wrap(lines, "Your gameplay mods differ.")
  diff = diff or { onlyMine = {}, onlyTheirs = {}, differing = {} }
  local function list(heading, mods)
    if #mods == 0 then return end
    wrap(lines, heading)
    for i, m in ipairs(mods) do
      if i > 2 then wrap(lines, ("and %d more."):format(#mods - 2)) break end
      wrap(lines, " " .. name(m.id))
    end
  end
  list(tostring(peerName or "THEY"):sub(1, 10) .. " has:", diff.onlyTheirs)
  list("You have:", diff.onlyMine)
  for i, row in ipairs(diff.differing) do
    if i > 2 then break end
    wrap(lines, row.sameVersion and (name(row.id) .. " data differs")
         or ("%s %s vs %s"):format(name(row.id):sub(1, 8), tostring(row.mine), tostring(row.theirs)))
  end
  if mode == "battle" then
    wrap(lines, "Link battle needs the same gameplay mods.")
  else
    wrap(lines, "Trading checks each POKeMON.")
  end
  return lines
end

-- the prompt for offline-only mods
function ModSets.offlineText(blockers)
  local names = {}
  for i, m in ipairs(blockers or {}) do
    if i > 2 then break end
    names[#names + 1] = name(m.id)
  end
  local s = table.concat(names, ", ")
  if #(blockers or {}) > #names then s = s .. (" +%d"):format(#blockers - #names) end
  return s
end

return ModSets
