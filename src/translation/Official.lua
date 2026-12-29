-- -- tr2: OFFICIAL TEXT FROM THE PLAYER'S OWN LOCALIZED COPY.
--
-- A machine translation of a whole game is never as good as the game's own
-- French / German / Japanese release.  So when the player owns that release
-- too, the launcher reads its text -- at run time, from the player's file --
-- and pairs it with the imported (English) game's text BY MESSAGE ID: the
-- same bank and line in both cartridges are the same message.  The result is
-- a catalog in the translator's own shape ({ [source] = final }, format 1)
-- kept in the player's save folder:
--
--   translations/official/<version>-<target>.json
--     { format = 1, kind = "official", catalog = {...}, meta = {...} }
--
-- Nothing from any cartridge ships with the project; this file only knows
-- where each DS game keeps its message archive.  Machine translation then
-- fills only the lines this catalog lacks (worker.lua), and Layers puts the
-- official lines on top (official > pack > machine).
--
-- What is solid: the DS games.  Platinum, HeartGold/SoulSilver and
-- Black/White address every line by bank + index and the localized
-- releases keep the same bank layout, which is checked bank by bank (a bank
-- whose line count differs is skipped, never guessed).  Gen 1-3 cartridges
-- address text by ROM pointer, and every language build moves every pointer;
-- pairing those needs per-build label maps this project does not have, so
-- those games use the official-name glossary + machine translation instead.

local Json = require("src.link.Json")

local Official = {}
Official.FORMAT = 1
Official.KIND = "official"

-- version -> what the localized cartridge must be.  `family` is the first
-- three letters of the DS game code; the fourth is the region/language.
Official.GAMES = {
  platinum   = { family = "CPU", gen = 4, name = "Pokémon Platinum", text = "/msgdata/pl_msg.narc" },
  heartgold  = { family = "IPK", gen = 4, name = "Pokémon HeartGold", text = "/a/0/2/7" },
  soulsilver = { family = "IPG", gen = 4, name = "Pokémon SoulSilver", text = "/a/0/2/7" },
  black      = { family = "IRB", gen = 5, name = "Pokémon Black" },
  white      = { family = "IRA", gen = 5, name = "Pokémon White" },
}
Official.GEN5_ARCHIVES = { { which = "system", path = "/a/0/0/2" }, { which = "story", path = "/a/0/0/3" } }

-- The DS game code's last letter.  E/O/P/U are English releases.
Official.REGION = { E = "en", O = "en", P = "en", U = "en", D = "de", F = "fr",
                    I = "it", S = "es", J = "ja", K = "ko" }
Official.LANGUAGE_NAME = { en = "English", de = "German", fr = "French", it = "Italian",
                           es = "Spanish", ja = "Japanese", ko = "Korean" }

-- A bank must keep at least this share of its lines' layout for the copy to
-- count as the same game at all (a hack or a different revision fails here).
Official.MIN_BANK_SHARE = 0.5

function Official.supported(version) return Official.GAMES[version] ~= nil end

function Official.path(version, target)
  assert(tostring(version):match("^[%w_%-]+$") and tostring(target):match("^[%w_%-]+$"))
  return "translations/official/" .. version .. "-" .. target .. ".json"
end

-- Which language a DS header is, and whether it is the same game as
-- `version`.  -> language or nil, sentence for the player.
function Official.classify(header, version, sourceLanguage)
  local game = Official.GAMES[version]
  if not game then
    return nil, "Official text works for the DS games (Platinum, HeartGold, SoulSilver, Black, White). "
      .. "Other games use official names plus machine translation."
  end
  local code = type(header) == "table" and header.gameCode or nil
  if type(code) ~= "string" or #code ~= 4 then
    return nil, "That file is not a DS cartridge."
  end
  if code:sub(1, 3) ~= game.family then
    return nil, ("That file is %s (%s), not %s. Choose your own copy of the same game in another language.")
      :format(tostring(header.title or "another game"), code, game.name)
  end
  local lang = Official.REGION[code:sub(4, 4)]
  if not lang then
    return nil, ("Could not tell which language %s (%s) is."):format(tostring(header.title or "that copy"), code)
  end
  if lang == (sourceLanguage or "en") then
    return nil, ("That copy is in %s, the same language as the imported game. Choose a copy in the language you want.")
      :format(Official.LANGUAGE_NAME[lang] or lang)
  end
  return lang
end

-- Every line of the cartridge's message archive(s), under the labels the
-- engine's text.lua uses.  `rom` needs only :read(path).
local function bankOf(label) return type(label) == "string" and label:match("^(.*)_%d+$") or nil end
Official.bankOf = bankOf

function Official.decode(rom, version)
  local game = assert(Official.GAMES[version], "no official-text layout for " .. tostring(version))
  local Narc = require("src.import.NarcArchive")
  local out, stats = {}, { banks = 0, badBanks = 0, strings = 0 }
  local function archive(path)
    local bytes = rom:read(path)
    if not bytes then return nil end
    return Narc.parse(bytes)
  end
  if game.gen == 4 then
    local Gen4Text = require("src.import.Gen4Text")
    local arc = archive(game.text)
    if not arc then return nil, "That copy has no message archive where " .. game.name .. " keeps it." end
    for b = 0, arc.count - 1 do
      local ok = pcall(function()
        local bank = assert(Gen4Text.bank(arc:get(b)))
        for i = 0, bank.count - 1 do
          out[Gen4Text.label(b, i)] = Gen4Text.render(Gen4Text.codes(bank, i)) or ""
          stats.strings = stats.strings + 1
        end
      end)
      if ok then stats.banks = stats.banks + 1 else stats.badBanks = stats.badBanks + 1 end
    end
  else
    local Gen5Text = require("src.import.Gen5Text")
    for _, spec in ipairs(Official.GEN5_ARCHIVES) do
      local arc = archive(spec.path)
      if not arc then return nil, "That copy has no message archive where " .. game.name .. " keeps it." end
      for b = 0, arc.count - 1 do
        local ok = pcall(function()
          local bank = assert(Gen5Text.bank(arc:get(b)))
          for i, s in pairs(bank) do
            out[Gen5Text.label(spec.which, b, i)] = s
            -- the story banks answer to the Gen 4 spelling too (RomExtractorGen5)
            if spec.which == "story" then out[("TEXT_B%04d_%05d"):format(b, i)] = s end
            stats.strings = stats.strings + 1
          end
        end)
        if ok then stats.banks = stats.banks + 1 else stats.badBanks = stats.badBanks + 1 end
      end
    end
  end
  return out, stats
end

-- A character the decoder had no glyph for comes out as {XXXX}; a line with
-- one is left to the machine rather than shown with a code in it.
local function unknownChar(text) return text:find("{%x%x%x%x}") ~= nil end

-- Pair the imported game's lines with the official ones by label.
-- -> catalog { [source] = official }, stats
function Official.pair(sourceText, officialText)
  local srcCount, offCount = {}, {}
  for label in pairs(sourceText) do local b = bankOf(label); if b then srcCount[b] = (srcCount[b] or 0) + 1 end end
  for label in pairs(officialText) do local b = bankOf(label); if b then offCount[b] = (offCount[b] or 0) + 1 end end
  local stats = { lines = 0, paired = 0, missing = 0, bankMismatch = 0, unknownChars = 0, conflicts = 0,
                  banks = 0, banksMatched = 0 }
  for b, n in pairs(srcCount) do
    stats.banks = stats.banks + 1
    if offCount[b] == n then stats.banksMatched = stats.banksMatched + 1 end
  end
  local votes = {}
  for label, src in pairs(sourceText) do
    if type(src) == "string" and not src:match("^%s*$") then
      stats.lines = stats.lines + 1
      local b, off = bankOf(label), officialText[label]
      if not b or srcCount[b] ~= offCount[b] then stats.bankMismatch = stats.bankMismatch + 1
      elseif type(off) ~= "string" or off:match("^%s*$") then stats.missing = stats.missing + 1
      elseif unknownChar(off) and not unknownChar(src) then stats.unknownChars = stats.unknownChars + 1
      else
        stats.paired = stats.paired + 1
        local v = votes[src]
        if not v then v = {}; votes[src] = v end
        v[off] = (v[off] or 0) + 1
      end
    end
  end
  -- one English line used in several places can have several official
  -- wordings: the most used one wins (ties: the first in byte order, so the
  -- result is the same every time)
  local catalog = {}
  for src, v in pairs(votes) do
    local best, bestN, kinds = nil, -1, 0
    for off, n in pairs(v) do
      kinds = kinds + 1
      if n > bestN or (n == bestN and off < best) then best, bestN = off, n end
    end
    if kinds > 1 then stats.conflicts = stats.conflicts + 1 end
    catalog[src] = best
  end
  stats.coverage = stats.lines > 0 and stats.paired / stats.lines or 0
  stats.bankShare = stats.banks > 0 and stats.banksMatched / stats.banks or 0
  return catalog, stats
end

-- The imported game's own text.lua, as the worker reads it.
function Official.sourceText(version)
  local info = require("src.core.GameVersion").info(version) or {}
  local prefix = info.cachePrefix or ""
  local root = require("src.import.CacheFs").root() or love.filesystem.getSaveDirectory()
  local bytes
  local file = io.open(root .. "/" .. prefix .. "data/generated/text.lua", "rb")
  if file then bytes = file:read("*a"); file:close()
  elseif prefix ~= "" and require("src.import.CacheFs").mountPack(prefix) then
    bytes = love.filesystem.read(prefix .. "data/generated/text.lua")
  end
  if not bytes then return nil end
  local chunk = loadstring(bytes, "official source text")
  if not chunk then return nil end
  setfenv(chunk, {})
  local ok, t = pcall(chunk)
  return ok and type(t) == "table" and t or nil
end

-- The whole flow behind the launcher's "Use official text from my copy".
-- `deps` (tests) may supply openRom(path) and sourceText(version).
-- -> meta table, or nil + a sentence for the player.
function Official.importFile(path, version, sourceLanguage, deps)
  deps = deps or {}
  local openRom = deps.openRom or function(p) return require("src.import.NdsRom").open(p) end
  local rom, why = openRom(path)
  if not rom then return nil, "Could not open that file: " .. tostring(why) end
  local header = rom:header()
  local lang, reason = Official.classify(header, version, sourceLanguage)
  if not lang then if rom.close then rom:close() end; return nil, reason end
  local official, dstats = Official.decode(rom, version)
  if rom.close then rom:close() end
  if not official then return nil, dstats end
  local source = (deps.sourceText or Official.sourceText)(version)
  if not source then return nil, "Import this game first; its text is what the official lines are matched to." end
  local catalog, stats = Official.pair(source, official)
  if stats.bankShare < Official.MIN_BANK_SHARE then
    return nil, ("That copy's text is laid out differently (%d of %d message banks match), so its lines can't be matched safely.")
      :format(stats.banksMatched, stats.banks)
  end
  local meta = { language = lang, gameCode = header.gameCode, title = header.title, romVersion = header.romVersion,
                 version = version, lines = stats.lines, paired = stats.paired, missing = stats.missing,
                 bankMismatch = stats.bankMismatch, unknownChars = stats.unknownChars, conflicts = stats.conflicts,
                 banks = stats.banks, banksMatched = stats.banksMatched, decodedBanks = dstats.banks,
                 badBanks = dstats.badBanks, coverage = stats.coverage }
  local write = deps.write or function(rel, bytes)
    love.filesystem.createDirectory("translations/official")
    return love.filesystem.write(rel, bytes)
  end
  local okW = write(Official.path(version, lang),
    Json.encode({ format = Official.FORMAT, kind = Official.KIND, target = lang, catalog = catalog, meta = meta }))
  if not okW then return nil, "Could not save the official text in the translations folder." end
  -- a small copy of meta, so the launcher can describe it without loading the catalog
  write(Official.path(version, lang):gsub("%.json$", ".meta.json"), Json.encode(meta))
  return meta, catalog
end

-- The official copies saved for `version`: { { language, meta }... }.
function Official.installed(version)
  local out = {}
  if not Official.GAMES[version] then return out end
  for _, lang in ipairs({ "en", "de", "fr", "it", "es", "ja", "ko" }) do
    local rel = Official.path(version, lang)
    if love.filesystem.getInfo(rel) then
      local bytes = love.filesystem.read((rel:gsub("%.json$", ".meta.json")))
      local ok, meta = pcall(Json.decode, bytes or "")
      out[#out + 1] = { language = lang, meta = ok and type(meta) == "table" and meta or {} }
    end
  end
  return out
end

-- One line for the launcher: "French (POKEMON PL, CPUF): 45,118 of 46,053 lines".
function Official.describe(entry)
  local m = entry.meta or {}
  local function n(x)
    local s = tostring(math.floor(tonumber(x) or 0))
    return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
  end
  return ("%s (%s, %s): %s of %s lines official"):format(Official.LANGUAGE_NAME[entry.language] or entry.language,
    tostring(m.title or "?"), tostring(m.gameCode or "?"), n(m.paired), n(m.lines))
end

-- Stop using an official copy (the player's choice in the launcher).
function Official.remove(version, lang)
  local rel = Official.path(version, lang)
  love.filesystem.remove(rel)
  love.filesystem.remove((rel:gsub("%.json$", ".meta.json")))
end

-- The saved official catalog for version/target: catalog, meta -- or nil.
function Official.read(version, target, readFn)
  if not (version and target) or target == "original" or not Official.GAMES[version] then return nil end
  local bytes = (readFn or love.filesystem.read)(Official.path(version, target))
  if not bytes then return nil end
  local ok, doc = pcall(Json.decode, bytes)
  if not (ok and type(doc) == "table" and doc.format == Official.FORMAT and doc.kind == Official.KIND
          and type(doc.catalog) == "table") then return nil end
  local clean = {}
  for s, r in pairs(doc.catalog) do if type(s) == "string" and type(r) == "string" then clean[s] = r end end
  return clean, type(doc.meta) == "table" and doc.meta or {}
end

-- Official names for the machine pass's glossary: every record name / map
-- label the imported data shows that the official catalog has a line for,
-- with the spellings Glossary.build also protects (UPPER, no spaces).
function Official.names(data, catalog)
  local terms = {}
  if type(data) ~= "table" or type(catalog) ~= "table" then return terms end
  local function add(name)
    if type(name) ~= "string" or #name < 2 then return end
    local off = catalog[name]
    if type(off) ~= "string" or off:find("[{}\n]") then return end
    terms[name] = off
  end
  local Sources = require("src.translation.Sources")
  for _, set in ipairs(Sources.RECORDS) do
    for _, def in pairs(data[set] or {}) do if type(def) == "table" then add(def.name) end end
  end
  local function walk(t, depth)
    if depth > 6 then return end
    for k, v in pairs(t or {}) do
      if type(v) == "table" then walk(v, depth + 1)
      elseif (k == "name" or k == "label") then add(v) end
    end
  end
  for _, set in ipairs(Sources.LABEL_TABLES) do walk(data[set], 0) end
  return terms
end

return Official
