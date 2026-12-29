-- -- tr3: COMMUNITY TRANSLATION PACKS.
--
-- A machine translation is a start; a person who speaks the language does
-- better.  A pack is a file of hand-made lines for one game and one language
-- that players drop into their save folder:
--
--   <save folder>/translations/packs/<anything>.json   (or a data-only .lua)
--
--   { "kind": "rom-translation-pack", "format": 1,
--     "game": "platinum", "language": "fr",
--     "name": "Platinum FR fixes", "version": "1.2.0",
--     "authors": ["..."], "licence": "CC-BY-4.0",
--     "entries": [ { "id": "TEXT_B0412_00001", "source": "Bulbasaur", "text": "Bulbizarre" }, ... ] }
--
-- An entry names its line by message id ("id", the label in the game's
-- text.lua, when known) and/or by the English source string ("source").  A
-- pack may instead carry "catalog": { [source] = text } (the translator's own
-- format 1 shape).  An entry with an empty "text" is a line still to do.
--
-- Layers puts packs between the machine and official text:
--   official (the player's own localized copy) > pack > machine.
--
-- Every entry is checked against this player's game before it is used: the
-- same {codes} / %s placeholders, no page break in a one-line field, and no
-- line wider than the game's text box (or more lines a box than it shows).
-- A line that fails is left to the layers below and listed in the report.
--
-- Packs are compiled on the main thread into one catalog per game/language,
--   translations/packs/compiled/<version>-<target>.json  (format 1, kind "pack")
-- which is all Layers (and the worker thread) ever read.

local Json = require("src.link.Json")

local Packs = {}

Packs.KIND = "rom-translation-pack"
Packs.FORMAT = 1
Packs.DIR = "translations/packs"
Packs.COMPILED_DIR = "translations/packs/compiled"
Packs.EXPORT_DIR = "translations/packs/export"
Packs.STATE = "translations/packs/state.json"
Packs.MAX_BYTES = 48 * 1024 * 1024
Packs.MAX_ENTRIES = 250000
Packs.MAX_REPORT = 200
-- a game whose own text can't be read (not imported yet) is measured against
-- its generation's dialogue box, in characters
Packs.GAME_WIDTH = { [1] = 18, [2] = 18, [3] = 36, [4] = 38, [5] = 38 }

-- ---------------------------------------------------------------- text measure
local CHAR = "[%z\1-\127\194-\244][\128-\191]*"
local function codepoint(c)
  local b = c:byte(1)
  if b < 0x80 then return b end
  if b < 0xE0 then return (b % 0x20) * 64 + (c:byte(2) % 64) end
  if b < 0xF0 then return (b % 0x10) * 4096 + (c:byte(2) % 64) * 64 + (c:byte(3) % 64) end
  return (b % 0x08) * 262144 + (c:byte(2) % 64) * 4096 + (c:byte(3) % 64) * 64 + (c:byte(4) % 64)
end
local function charWidth(c, wide)
  if wide and codepoint(c) >= 0x2E80 then return 2 end
  return 1
end
local function codeWidth(code)
  local ok, P = pcall(require, "src.translation.PlanV2")
  if ok and P.codeWidth then return P.codeWidth(code) end
  return 7
end
local CODE = "{[^}]*}"
local FMT = "%%[-+ #0]*%d*%.?%d*[cdeEfgGiouXxsq%%]"

-- the {codes} and %s formats of a string, sorted (a multiset)
function Packs.codes(s)
  local out, i = {}, 1
  while i <= #s do
    local a, b = s:find(CODE, i)
    local fa, fb = s:find(FMT, i)
    if fa and (not a or fa < a) then a, b = fa, fb end
    if not a then break end
    out[#out + 1] = s:sub(a, b); i = b + 1
  end
  table.sort(out)
  return out
end

-- breaks between boxes / pages: \f \v \r, and Gen 5's run of newlines
local function boxBreaks(s)
  local n = select(2, s:gsub("[\f\v\r]", ""))
  for run in s:gmatch("\n\n+") do n = n + 1 end
  return n
end

-- menus laid out in columns keep their exact lines
local function layoutText(s)
  return s:find("\n  ") or s:find("^  ") or s:find("[\f\v\r]  ") or s:find("   ")
end

-- widest line (characters, codes estimated as the planner does) and most
-- lines between two box breaks; nil when the string has no breaks at all
function Packs.box(s, wide)
  if not s:find("[\n\f\v\r]") then return nil, nil end
  local W, L, lines = 0, 1, 0
  local at = 1
  while true do
    local ba, bb = s:find("[\n\f\v\r]", at)
    local body = s:sub(at, (ba or #s + 1) - 1)
    local brk = ba and s:sub(ba, bb)
    if brk == "\n" and s:sub(bb + 1, bb + 1) == "\n" then bb = select(2, s:find("^\n+", ba)); brk = "page" end
    local w, i = 0, 1
    while i <= #body do
      local a, b = body:find(CODE, i)
      local fa, fb = body:find(FMT, i)
      if fa and (not a or fa < a) then a, b = fa, fb end
      for c in body:sub(i, a and a - 1 or #body):gmatch(CHAR) do w = w + charWidth(c, wide) end
      if not a then break end
      w = w + codeWidth(body:sub(a, b)); i = b + 1
    end
    W = math.max(W, w); lines = lines + 1; L = math.max(L, lines)
    if not brk then break end
    if brk ~= "\n" then lines = 0 end
    at = bb + 1
  end
  return W, L
end

local function width1(s, wide)
  local w, i = 0, 1
  while i <= #s do
    local a, b = s:find(CODE, i)
    local fa, fb = s:find(FMT, i)
    if fa and (not a or fa < a) then a, b = fa, fb end
    for c in s:sub(i, a and a - 1 or #s):gmatch(CHAR) do w = w + charWidth(c, wide) end
    if not a then break end
    w = w + codeWidth(s:sub(a, b)); i = b + 1
  end
  return w
end

-- the game's dialogue box width: what nine in ten of its boxed messages
-- reach (the same rule the machine planner wraps to)
function Packs.dialogueWidth(text, generation)
  local widths = {}
  for _, s in pairs(type(text) == "table" and text or {}) do
    if type(s) == "string" and (s:find("[\f\v\r]") or s:find("\n\n", 1, true)) and not layoutText(s) then
      widths[#widths + 1] = (Packs.box(s))
    end
  end
  table.sort(widths)
  if #widths >= 20 then return widths[math.floor(#widths * 0.9)] end
  return Packs.GAME_WIDTH[generation or 0] or 38
end

-- ---------------------------------------------------------------- one entry
-- -> true, nil, warning | false, reason
-- opts: width (game dialogue width), wide (CJK glyphs count double in the
-- DS / GBA proportional fonts)
function Packs.checkEntry(source, text, opts)
  opts = opts or {}
  if type(source) ~= "string" or source == "" then return false, "no source line" end
  if type(text) ~= "string" or text == "" then return false, "empty" end
  if not text:find("^[%z\1-\127\194-\244][\128-\191]*") or text:find("[\192\193\245-\255]") then
    return false, "not UTF-8 text"
  end
  local a, b = Packs.codes(source), Packs.codes(text)
  if #a ~= #b then
    return false, ("placeholders/control codes differ (%d in the game, %d in the pack)"):format(#a, #b)
  end
  for i = 1, #a do
    if a[i] ~= b[i] then return false, "placeholder/control code changed: " .. a[i] .. " -> " .. b[i] end
  end
  local bare = text:gsub(CODE, ""):gsub(FMT, "")
  if bare:find("[{}]") then return false, "stray { or } (the game reads it as a code)" end
  if boxBreaks(source) == 0 and boxBreaks(text) > 0 then return false, "page break in a one-box line" end
  if not source:find("[\n\f\v\r]") then
    if text:find("[\n\f\v\r]") then return false, "line break in a one-line field" end
    local sw, tw = width1(source, false), width1(text, opts.wide)
    if tw > math.max(sw, 1) * 2 + 4 and tw > (opts.width or 38) then
      return true, nil, "much longer than the original; may not fit its field"
    end
    return true
  end
  local sW, sL = Packs.box(source, false)
  local tW, tL = Packs.box(text, opts.wide)
  if layoutText(source) then
    local _, sn = source:gsub("\n", ""); local _, tn = text:gsub("\n", "")
    if sn ~= tn then return false, "a laid-out menu must keep its lines" end
    if tW > sW then return false, ("a menu line is %d wide; the game's is %d"):format(tW, sW) end
    return true
  end
  local limit = math.max(sW or 0, opts.width or 0)
  if tW > limit then return false, ("a line is %d characters wide; the text box holds %d"):format(tW, limit) end
  local maxLines = math.max(sL or 1, 2)
  if tL > maxLines then return false, ("%d lines in one box; the game shows %d"):format(tL, maxLines) end
  return true
end

-- ---------------------------------------------------------------- reading packs
local function fsRead(rel) return love.filesystem.read(rel) end

-- data-only Lua: no globals, and a step budget so a loop can't hang the launcher
local function loadLuaPack(bytes, name)
  if bytes:sub(1, 1) == "\27" then return nil, "compiled Lua is not accepted" end
  local chunk, err = loadstring(bytes, "=pack " .. tostring(name))
  if not chunk then return nil, "Lua syntax error: " .. tostring(err) end
  setfenv(chunk, {})
  -- LuaJIT skips hooks in compiled code: keep the pack's code interpreted
  if jit and jit.off then jit.off(chunk, true) end
  local steps = 0
  debug.sethook(function()
    steps = steps + 1
    if steps > 2000 then error("pack runs too long", 2) end
  end, "", 1000)
  local ok, t = pcall(chunk)
  debug.sethook()
  if not ok then return nil, "Lua error: " .. tostring(t) end
  return t
end

-- bytes -> pack document or nil, reason
function Packs.parse(bytes, name)
  if type(bytes) ~= "string" or bytes == "" then return nil, "empty file" end
  if #bytes > Packs.MAX_BYTES then return nil, "file is too large" end
  local doc, why
  if tostring(name):lower():match("%.lua$") then doc, why = loadLuaPack(bytes, name)
  else
    if bytes:sub(1, 3) == "\239\187\191" then bytes = bytes:sub(4) end
    local ok, d = pcall(Json.decode, bytes)
    doc = ok and d or nil
    if not doc then why = "not valid JSON" end
  end
  if type(doc) ~= "table" then return nil, why or "not a pack" end
  if doc.kind ~= Packs.KIND then return nil, 'not a translation pack ("kind" must be "' .. Packs.KIND .. '")' end
  if tonumber(doc.format) ~= Packs.FORMAT then return nil, "pack format " .. tostring(doc.format) .. " is not supported (this launcher reads format 1)" end
  if type(doc.game) ~= "string" or doc.game == "" then return nil, 'no "game" (the game id, e.g. "platinum")' end
  if type(doc.language) ~= "string" or not doc.language:match("^[a-z][a-z][a-z]?$") then return nil, 'no "language" code (e.g. "fr")' end
  local entries = {}
  if type(doc.entries) == "table" then
    for _, e in ipairs(doc.entries) do
      if type(e) == "table" then entries[#entries + 1] = { id = e.id, source = e.source, text = e.text } end
    end
  end
  if type(doc.catalog) == "table" then
    local keys = {}
    for s in pairs(doc.catalog) do if type(s) == "string" then keys[#keys + 1] = s end end
    table.sort(keys)
    for _, s in ipairs(keys) do entries[#entries + 1] = { source = s, text = doc.catalog[s] } end
  end
  if #entries == 0 then return nil, 'no lines ("entries" or "catalog")' end
  if #entries > Packs.MAX_ENTRIES then return nil, "too many lines" end
  local authors = doc.authors
  if type(authors) == "string" then authors = { authors } end
  local list = {}
  for _, a in ipairs(type(authors) == "table" and authors or {}) do if type(a) == "string" then list[#list + 1] = a end end
  local function str(v, n) return type(v) == "string" and v:sub(1, n or 80) or nil end
  return { game = doc.game, language = doc.language, source = str(doc.source, 3) or "en",
           name = str(doc.name) or tostring(name), version = str(doc.version, 24) or "?",
           authors = list, licence = str(doc.licence) or str(doc.license) or "not stated",
           description = str(doc.description, 300), entries = entries }
end

-- ---------------------------------------------------------------- enabled state
function Packs.state()
  local ok, s = pcall(Json.decode, fsRead(Packs.STATE) or "")
  s = ok and type(s) == "table" and s or {}
  s.disabled = type(s.disabled) == "table" and s.disabled or {}
  return s
end
function Packs.isEnabled(id) return not Packs.state().disabled[id] end
function Packs.setEnabled(id, on)
  local s = Packs.state()
  s.disabled[id] = (not on) and true or nil
  love.filesystem.createDirectory(Packs.DIR)
  return love.filesystem.write(Packs.STATE, Json.encode({ disabled = s.disabled }))
end

-- every pack file in the folder: { file, id, ok, why, pack, enabled, size }
local parsedCache = {}
function Packs.list()
  local out = {}
  local items = love.filesystem.getDirectoryItems and love.filesystem.getDirectoryItems(Packs.DIR) or {}
  table.sort(items)
  local disabled = Packs.state().disabled
  for _, file in ipairs(items) do
    local lower = file:lower()
    if (lower:match("%.json$") or lower:match("%.lua$")) and file ~= "state.json" then
      local rel = Packs.DIR .. "/" .. file
      local info = love.filesystem.getInfo(rel)
      if not info or info.type == nil or info.type == "file" then
        local bytes = fsRead(rel)
        local key = rel .. ":" .. tostring(bytes and #bytes) .. ":" .. tostring(info and info.modtime)
        local c = parsedCache[rel]
        if not (c and c.key == key) then
          local pack, why = Packs.parse(bytes, file)
          c = { key = key, pack = pack, why = why, size = bytes and #bytes or 0 }
          parsedCache[rel] = c
        end
        local id = file:gsub("%.[^.]+$", "")
        out[#out + 1] = { file = file, id = id, ok = c.pack ~= nil, why = c.why, pack = c.pack,
                          enabled = not disabled[id], size = c.size, stamp = key }
      end
    end
  end
  return out
end

-- the packs that apply to one game / language, in the order they are laid
-- (a later file wins a line two packs both have)
function Packs.forGame(version, target)
  local out = {}
  for _, p in ipairs(Packs.list()) do
    if p.ok and p.pack.game == version and (target == nil or p.pack.language == target) then out[#out + 1] = p end
  end
  return out
end

-- ---------------------------------------------------------------- compile
function Packs.compiledPath(version, target)
  assert(tostring(version):match("^[%w_%-]+$") and tostring(target):match("^[%w_%-]+$"))
  return Packs.COMPILED_DIR .. "/" .. version .. "-" .. target .. ".json"
end
function Packs.reportPath(version, target)
  return (Packs.compiledPath(version, target):gsub("%.json$", ".report.json"))
end

local function stampOf(packs)
  local parts = {}
  for _, p in ipairs(packs) do parts[#parts + 1] = p.stamp .. (p.enabled and "+" or "-") end
  return table.concat(parts, "|")
end

local function generationOf(version)
  local ok, GV = pcall(require, "src.core.GameVersion")
  local okG, g = false, nil
  if ok and GV.generation then okG, g = pcall(GV.generation, version) end
  return okG and tonumber(g) or nil
end

local function shortLine(s)
  s = tostring(s or ""):gsub("[\n\f\v\r]", " ")
  if #s > 60 then s = s:sub(1, 57) .. "..." end
  return s
end

-- Build the pack layer for version/target from the enabled packs.
-- deps (tests): sourceText(version) -> text table or nil, force (ignore stamp)
-- -> catalog, report
function Packs.compile(version, target, deps)
  deps = deps or {}
  if not (version and target) or target == "original" then return {}, nil end
  local packs = Packs.forGame(version, target)
  local stamp = stampOf(packs)
  local rel = Packs.compiledPath(version, target)
  if not deps.force then
    local ok, doc = pcall(Json.decode, fsRead(rel) or "")
    if ok and type(doc) == "table" and doc.stamp == stamp and doc.kind == "pack" then
      local okR, report = pcall(Json.decode, fsRead(Packs.reportPath(version, target)) or "")
      return Packs.read(version, target) or {}, okR and report or nil
    end
  end
  local catalog = {}
  local report = { version = version, target = target, packs = {}, applied = 0, rejected = 0, todo = 0,
                   unmatched = 0, warnings = 0, problems = {} }
  local active = {}
  for _, p in ipairs(packs) do if p.enabled then active[#active + 1] = p end end
  local text = nil
  if #active > 0 then
    local getText = deps.sourceText or function(v)
      local ok, t = pcall(function() return require("src.translation.Official").sourceText(v) end)
      return ok and t or nil
    end
    text = getText(version)
  end
  local known = {}
  for _, s in pairs(text or {}) do if type(s) == "string" then known[s] = true end end
  local opts = { width = Packs.dialogueWidth(text, generationOf(version)),
                 wide = target == "ja" or target == "zh" or target == "ko" }
  report.width = opts.width
  local function problem(p, e, why)
    report.rejected = report.rejected + 1
    if #report.problems < Packs.MAX_REPORT then
      report.problems[#report.problems + 1] = { pack = p.file, id = e.id, source = shortLine(e.source), why = why }
    end
  end
  for _, p in ipairs(active) do
    local stat = { file = p.file, name = p.pack.name, version = p.pack.version, applied = 0, rejected = 0, todo = 0 }
    for _, e in ipairs(p.pack.entries) do
      local src = type(e.source) == "string" and e.source or nil
      local byId = type(e.id) == "string" and text and text[e.id] or nil
      if byId ~= nil and type(byId) ~= "string" then byId = nil end
      local bad
      if byId and src and src ~= byId then bad = "message id " .. e.id .. " is a different line in this copy" end
      src = byId or src
      if not bad and not src then bad = e.id and ("message id " .. tostring(e.id) .. " is not in this game") or "no source line" end
      if bad then problem(p, e, bad); stat.rejected = stat.rejected + 1
      elseif type(e.text) ~= "string" or e.text == "" then report.todo = report.todo + 1; stat.todo = stat.todo + 1
      else
        local ok, why, warn = Packs.checkEntry(src, e.text, opts)
        if ok then
          catalog[src] = e.text
          stat.applied = stat.applied + 1
          if text and not known[src] then report.unmatched = report.unmatched + 1 end
          if warn then
            report.warnings = report.warnings + 1
            if #report.problems < Packs.MAX_REPORT then
              report.problems[#report.problems + 1] = { pack = p.file, id = e.id, source = shortLine(src), warning = warn }
            end
          end
        else problem(p, e, why); stat.rejected = stat.rejected + 1 end
      end
    end
    report.packs[#report.packs + 1] = stat
  end
  for _ in pairs(catalog) do report.applied = report.applied + 1 end
  report.textKnown = text ~= nil
  love.filesystem.createDirectory(Packs.COMPILED_DIR)
  love.filesystem.write(rel, Json.encode({ format = 1, kind = "pack", version = version, target = target,
    stamp = stamp, catalog = catalog }))
  love.filesystem.write(Packs.reportPath(version, target), Json.encode(report))
  return catalog, report
end

-- The compiled pack layer -- what Layers.providers.pack returns.
function Packs.read(version, target, readFn)
  if not (version and target) or target == "original" then return nil end
  local okP, rel = pcall(Packs.compiledPath, version, target)
  if not okP then return nil end
  local bytes = (readFn or fsRead)(rel)
  if not bytes then return nil end
  local ok, doc = pcall(Json.decode, bytes)
  if not (ok and type(doc) == "table" and doc.format == 1 and doc.kind == "pack" and type(doc.catalog) == "table") then return nil end
  local clean, any = {}, false
  for s, r in pairs(doc.catalog) do if type(s) == "string" and type(r) == "string" then clean[s] = r; any = true end end
  return any and clean or nil
end

-- One line for the launcher about a listed pack.
function Packs.describe(p)
  if not p.ok then return "Can't be used: " .. tostring(p.why) end
  local k = p.pack
  local names = { fr = "French", de = "German", es = "Spanish", it = "Italian", ja = "Japanese", ko = "Korean" }
  local okL, L = pcall(require, "src.translation.Languages")
  if okL then for _, v in ipairs(L) do names[v[1]] = v[2] end end
  return ("%s, v%s, by %s, licence %s, %d lines."):format(names[k.language] or k.language, k.version,
    #k.authors > 0 and table.concat(k.authors, ", ") or "unknown", k.licence, #k.entries)
end

-- ---------------------------------------------------------------- starter export
-- The current catalog of a game as a pack translators can start from: every
-- line of the game's text (by message id) with the machine / pack line it
-- shows now, and an empty "text" for lines nothing covers.  Lines that come
-- from the player's own localized copy are left blank (that wording is the
-- player's cartridge, not something to pass around).  The file goes to
-- translations/packs/export/ so it is not itself loaded as a pack.
-- deps (tests): sourceText, machine (catalog), official (catalog)
-- -> rel path, stats | nil, reason
function Packs.exportStarter(version, source, target, deps)
  deps = deps or {}
  if not version or not target or target == "original" then return nil, "Choose a translation LANGUAGE first." end
  local text = deps.sourceText and deps.sourceText(version) or nil
  if not deps.sourceText then
    local ok, t = pcall(function() return require("src.translation.Official").sourceText(version) end)
    text = ok and t or nil
  end
  local machine = deps.machine
  if not machine then
    local okM, doc = pcall(Json.decode, fsRead("translations/" .. version .. "-" .. source .. "-" .. target .. ".json") or "")
    machine = okM and type(doc) == "table" and type(doc.catalog) == "table" and doc.catalog or {}
  end
  local pack = deps.pack or Packs.compile(version, target) or {}
  local official = deps.official
  if official == nil then
    local okO, c = pcall(function() return (require("src.translation.Official").read(version, target)) end)
    official = okO and c or {}
  end
  if not text and not next(machine) and not next(pack) then
    return nil, "Nothing to export yet: import this game (and translate it) first."
  end
  local wide = target == "ja" or target == "zh" or target == "ko"
  local width = Packs.dialogueWidth(text, generationOf(version))
  local lines, seen = {}, {}
  local stats = { lines = 0, machine = 0, pack = 0, official = 0, todo = 0 }
  local function add(id, src)
    if type(src) ~= "string" or src == "" or seen[src] then return end
    seen[src] = true
    local t, origin = "", "todo"
    if official[src] then origin = "official"; stats.official = stats.official + 1
    elseif type(pack[src]) == "string" then t, origin = pack[src], "pack"; stats.pack = stats.pack + 1
    elseif type(machine[src]) == "string" then t, origin = machine[src], "machine"; stats.machine = stats.machine + 1
    else stats.todo = stats.todo + 1 end
    local W, L = Packs.box(src, false)
    local e = { id = id, source = src, text = t, origin = origin }
    if W then e.box = { width = math.max(W, width), lines = math.max(L or 1, 2) } end
    lines[#lines + 1] = Json.encode(e)
    stats.lines = stats.lines + 1
  end
  local labels = {}
  for k, v in pairs(text or {}) do if type(k) == "string" and type(v) == "string" then labels[#labels + 1] = k end end
  table.sort(labels)
  for _, k in ipairs(labels) do add(k, text[k]) end
  -- names, menus and engine lines the catalog has but text.lua doesn't
  local rest = {}
  for s in pairs(machine) do if type(s) == "string" and not seen[s] then rest[#rest + 1] = s end end
  for s in pairs(pack) do if type(s) == "string" and not seen[s] then rest[#rest + 1] = s end end
  table.sort(rest)
  for _, s in ipairs(rest) do add(nil, s) end
  local head = Json.encode({ kind = Packs.KIND, format = Packs.FORMAT, game = version, language = target, source = source,
    name = version .. " " .. target .. " starter pack", version = "0.1.0", authors = {}, licence = "choose one (e.g. CC-BY-4.0)",
    description = "Exported by the launcher. Fill in \"text\"; keep every {code} and %s; keep lines within box.width characters and box.lines lines a box. Delete \"origin\" lines you don't need." })
  local body = head:sub(1, -2) .. ',"entries":[\n' .. table.concat(lines, ",\n") .. "\n]}\n"
  love.filesystem.createDirectory(Packs.EXPORT_DIR)
  local rel = Packs.EXPORT_DIR .. "/" .. version .. "-" .. target .. "-starter.json"
  if not love.filesystem.write(rel, body) then return nil, "Could not write the export file." end
  return rel, stats
end

return Packs
